`timescale 1ns / 1ps

module riscv_core (
    input  logic        clk,
    input  logic        reset,
    input  logic        ext_irq,

    output logic [31:0] instr_addr,
    input  logic [31:0] instr_data,

    output logic [31:0] ax_awaddr, ax_wdata,
    output logic        ax_awvalid, ax_wvalid, ax_bready, ax_arvalid, ax_rready,
    output logic [3:0]  ax_wstrb,
    input  logic        ax_awready, ax_wready, ax_bvalid, ax_arready, ax_rvalid,
    input  logic [31:0] ax_rdata
);
`timescale 1ns / 1ps


    // ========================================================================
    // KABLO TANIMLAMALARI (İstasyonlar Arası Ağ)
    // ========================================================================
    // ========================================================================
    // KABLO TANIMLAMALARI (İstasyonlar Arası Ağ)
    // ========================================================================
    logic [31:0] if_pc_current, if_pc_next;
    logic [31:0] id_pc, id_instr;
    logic [31:0] id_rs1_data, id_rs2_data, id_imm;
    logic        id_reg_write, id_mem_to_reg, id_mem_write, id_branch, id_jump, id_jalr, id_alu_src;
    logic [3:0]  id_alu_ctrl;
    
    logic [31:0] ex_pc, ex_rs1_data, ex_rs2_data, ex_imm;
    logic [4:0]  ex_rd_addr, ex_rs1_addr, ex_rs2_addr;
    logic        ex_reg_write, ex_mem_to_reg, ex_mem_write, ex_branch, ex_jump, ex_jalr, ex_alu_src;
    logic [3:0]  ex_alu_ctrl;
    logic [31:0] ex_alu_result, ex_pc_target;
    logic        ex_zero;
    
    logic [1:0]  forward_a, forward_b;
    logic [31:0] alu_in_a, forwarded_rs2_data, ex_alu_b_in;

    logic [31:0] mem_pc, mem_alu_result, mem_rs2_data, mem_pc_target;
    logic [4:0]  mem_rd_addr;
    logic        mem_reg_write, mem_mem_to_reg, mem_mem_write, mem_branch, mem_jump, mem_jalr, mem_zero;
    logic        mem_take_branch;

    logic [31:0] wb_pc, wb_alu_result, wb_read_data;
    logic [4:0]  wb_rd_addr;
    logic        wb_reg_write, wb_mem_to_reg, wb_jump, wb_jalr;
    logic [31:0] wb_write_data;

    logic core_stall, hazard_stall, flush_if_id, flush_id_ex;


    // ========================================================================
    // 1. AŞAMA: IF (INSTRUCTION FETCH - GETİR)
    // ========================================================================
    // Zıplama kararını MEM aşamasından alıyoruz (Şimdilik)
    assign mem_take_branch = (mem_branch & mem_zero) | mem_jump;
    
    // PC Kavşağı
    assign if_pc_next = mem_take_branch ? mem_pc_target : 
                        mem_jalr        ? mem_alu_result : 
                                          (if_pc_current + 32'd4);

    pc u_pc (
        .clk(clk), .reset(reset), 
        .en(~core_stall & hazard_stall), // AXI meşgulse PC'yi dondur
        .next_pc(if_pc_next), 
        .pc(if_pc_current)
    );

    assign instr_addr = if_pc_current;

    // DUVAR 1: IF -> ID
    pipe_if_id u_pipe_if_id (
        .clk(clk), .reset(reset),
        .stall(hazard_stall | core_stall), .flush_if_id(flush_if_id),
        .if_pc(if_pc_current), .if_instr(instr_data),
        .id_pc(id_pc), .id_instr(id_instr)
    );


    // ID 
     
    ctrl u_ctrl (
        .opcode(id_instr[6:0]), .funct3(id_instr[14:12]), .funct7_5(id_instr[31:25]),
        .reg_write(id_reg_write), .mem_to_reg(id_mem_to_reg), .mem_write(id_mem_write),
        .branch(id_branch), .jump(id_jump), .jalr(id_jalr), .alu_src(id_alu_src),
        .alu_ctrl(id_alu_ctrl)
    );

    imm_ext u_imm_ext (
        .instr(id_instr),
        .imm_out(id_imm)
    );

    regfile u_regfile (
        .clk(clk),
        .we(wb_reg_write),               
        .rs1(id_instr[19:15]),     
        .rs2(id_instr[24:20]),     
        .rd(wb_rd_addr),                
        .write_data(wb_write_data),     
        .read_data1(id_rs1_data),        
        .read_data2(id_rs2_data)         
    );

    //  ID -> EX
    pipe_id_ex u_pipe_id_ex (
        .clk(clk), .reset(reset),
        .id_pc(id_pc), .id_rs1_data(id_rs1_data), .id_rs2_data(id_rs2_data), 
        .id_imm(id_imm), .id_rd_addr(id_instr[11:7]),
        .id_reg_write(id_reg_write), .id_mem_to_reg(id_mem_to_reg), .id_mem_write(id_mem_write),
        .id_branch(id_branch), .id_jump(id_jump), .id_jalr(id_jalr), 
        .id_alu_src(id_alu_src), .id_alu_ctrl(id_alu_ctrl),
        
        .ex_pc(ex_pc), .ex_rs1_data(ex_rs1_data), .ex_rs2_data(ex_rs2_data), 
        .ex_imm(ex_imm), .ex_rd_addr(ex_rd_addr),
        .ex_reg_write(ex_reg_write), .ex_mem_to_reg(ex_mem_to_reg), .ex_mem_write(ex_mem_write),
        .ex_branch(ex_branch), .ex_jump(ex_jump), .ex_jalr(ex_jalr), 
        .ex_alu_src(ex_alu_src), .ex_alu_ctrl(ex_alu_ctrl)
    );


    // ========================================================================
    // 3. AŞAMA: EX (EXECUTE - ÇALIŞTIR)
    // ========================================================================
    forwarding_unit u_fwd (
        .ex_rs1_addr(ex_rs1_addr), .ex_rs2_addr(ex_rs2_addr),
        .mem_reg_write(mem_reg_write), .mem_rd_addr(mem_rd_addr),
        .wb_reg_write(wb_reg_write), .wb_rd_addr(wb_rd_addr),
        .forward_a(forward_a), .forward_b(forward_b)
    );

    hazard_unit u_hazard (
        .id_rs1_addr(id_instr[19:15]),
        .id_rs2_addr(id_instr[24:20]),
        .ex_mem_to_reg(ex_mem_to_reg),
        .ex_rd_addr(ex_rd_addr),
        .mem_take_branch(mem_take_branch), // PC kavşağından gelen Zıplama bilgisi
        
        .stall(hazard_stall),
        .flush_if_id(flush_if_id),
        .flush_id_ex(flush_id_ex)
    );

    // MUX'lar: ALU'ya Çekmecedeki eski çöp veri mi girecek, yoksa zaman makinesiyle gelen yeni veri mi?
    assign alu_in_a = (forward_a == 2'b10) ? mem_alu_result :
                      (forward_a == 2'b01) ? wb_write_data :
                                             ex_rs1_data;

    assign forwarded_rs2_data = (forward_b == 2'b10) ? mem_alu_result :
                                (forward_b == 2'b01) ? wb_write_data :
                                                       ex_rs2_data;
    
    assign ex_alu_b_in = ex_alu_src ? ex_imm : ex_rs2_data;
    
    // Zıplama hedef adresi hesaplama
    assign ex_pc_target = ex_pc + ex_imm;

    alu u_alu (
        .a(ex_rs1_data), .b(ex_alu_b_in),
        .alu_ctrl(ex_alu_ctrl),
        .result(ex_alu_result), .zero(ex_zero)
    );

    // DUVAR 3: EX -> MEM
    pipe_ex_mem u_pipe_ex_mem (
        .clk(clk), .reset(reset),
        .ex_pc(ex_pc), .ex_alu_result(ex_alu_result), .ex_rs2_data(ex_rs2_data), 
        .ex_rd_addr(ex_rd_addr), .ex_zero(ex_zero), .ex_pc_target(ex_pc_target),
        .ex_reg_write(ex_reg_write), .ex_mem_to_reg(ex_mem_to_reg), .ex_mem_write(ex_mem_write),
        .ex_branch(ex_branch), .ex_jump(ex_jump), .ex_jalr(ex_jalr),
        
        .mem_pc(mem_pc), .mem_alu_result(mem_alu_result), .mem_rs2_data(mem_rs2_data), 
        .mem_rd_addr(mem_rd_addr), .mem_zero(mem_zero), .mem_pc_target(mem_pc_target),
        .mem_reg_write(mem_reg_write), .mem_mem_to_reg(mem_mem_to_reg), .mem_mem_write(mem_mem_write),
        .mem_branch(mem_branch), .mem_jump(mem_jump), .mem_jalr(mem_jalr)
    );


    // ========================================================================
    // 4. AŞAMA: MEM (MEMORY - HAFIZA VE AXI KONTROLCÜSÜ)
    // ========================================================================
    logic axi_done;
    logic mem_read;
    assign mem_read = mem_mem_to_reg; // C kodundan okuma emri

    assign axi_done = (mem_mem_write & ax_bvalid) | (mem_read & ax_rvalid);
    assign core_stall = (mem_mem_write | mem_read) & ~axi_done; 

    // AXI4-Lite Çevirmen FSM
    typedef enum logic [1:0] {IDLE, WAIT_READY, WAIT_RESP} axi_state_t;
    axi_state_t axi_state;

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            axi_state <= IDLE;
            ax_awvalid <= 0; ax_wvalid  <= 0; ax_bready  <= 0;
            ax_arvalid <= 0; ax_rready  <= 0;
        end else begin
            case (axi_state)
                IDLE: begin
                    if (mem_mem_write) begin
                        ax_awvalid <= 1; ax_wvalid  <= 1;
                        ax_awaddr  <= mem_alu_result; ax_wdata   <= mem_rs2_data;
                        ax_wstrb   <= 4'b1111;
                        axi_state <= WAIT_READY;
                    end else if (mem_read) begin
                        ax_arvalid <= 1; data_axi.araddr  <= mem_alu_result;
                        axi_state <= WAIT_READY;
                    end
                end
                WAIT_READY: begin
                    if (mem_mem_write && ax_awready && ax_wready) begin
                        ax_awvalid <= 0; ax_wvalid  <= 0; ax_bready  <= 1;
                        axi_state <= WAIT_RESP;
                    end
                    else if (mem_read && ax_arready) begin
                        ax_arvalid <= 0; ax_rready  <= 1; 
                        axi_state <= WAIT_RESP;
                    end
                end
                WAIT_RESP: begin
                    if (mem_mem_write && ax_bvalid) begin
                        ax_bready <= 0; axi_state <= IDLE;
                    end
                    else if (mem_read && ax_rvalid) begin
                        ax_rready <= 0; axi_state <= IDLE;
                    end
                end
            endcase
        end
    end

    // DUVAR 4: MEM -> WB
    pipe_mem_wb u_pipe_mem_wb (
        .clk(clk), .reset(reset),
        .mem_pc(mem_pc), .mem_alu_result(mem_alu_result), 
        .mem_read_data(ax_rdata), .mem_rd_addr(mem_rd_addr),
        .mem_reg_write(mem_reg_write), .mem_mem_to_reg(mem_mem_to_reg), 
        .mem_jump(mem_jump), .mem_jalr(mem_jalr),
        
        .wb_pc(wb_pc), .wb_alu_result(wb_alu_result), 
        .wb_read_data(wb_read_data), .wb_rd_addr(wb_rd_addr),
        .wb_reg_write(wb_reg_write), .wb_mem_to_reg(wb_mem_to_reg), 
        .wb_jump(wb_jump), .wb_jalr(wb_jalr)
    );


    // ========================================================================
    // 5. AŞAMA: WB (WRITEBACK - GERİ YAZMA)
    // ========================================================================
    // Zıplama (JAL/JALR) varsa PC+4'ü kaydet, yoksa RAM'den okunanı veya ALU sonucunu kaydet
    assign wb_write_data = (wb_jump | wb_jalr) ? (wb_pc + 32'd4) : 
                           (wb_mem_to_reg)     ? wb_read_data : wb_alu_result;

endmodule