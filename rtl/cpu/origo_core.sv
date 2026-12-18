`timescale 1ns / 1ps

// 5-stage pipelined RV32I core with Zicsr/MRET support.
// Instruction fetch uses a dedicated synchronous-result ROM port; all data
// loads/stores go out through the AXI4-Lite master interface.
module origo_core (
    input  logic        clk,
    input  logic        reset,
    input  logic        ext_irq,

    output logic [31:0] instr_addr,
    input  logic [31:0] instr_data,

    axi4_lite_if.master m_axi
);
    // ---------------------------------------------------------------- IF/ID
    logic [31:0] pc_current, pc_next;
    logic [31:0] id_pc, id_instr;
    logic        id_valid;

    logic [31:0] id_rs1_data, id_rs2_data, id_imm;
    logic        id_reg_write, id_mem_to_reg, id_mem_write;
    logic        id_branch, id_jump, id_jalr, id_alu_src, id_lui, id_auipc, id_csr;
    logic [3:0]  id_alu_ctrl;

    // ------------------------------------------------------------------- EX
    logic [31:0] ex_pc, ex_rs1_data, ex_rs2_data, ex_imm;
    logic [4:0]  ex_rd_addr, ex_rs1_addr, ex_rs2_addr;
    logic [2:0]  ex_funct3;
    logic        ex_reg_write, ex_mem_to_reg, ex_mem_write;
    logic        ex_branch, ex_jump, ex_jalr, ex_alu_src, ex_lui, ex_auipc, ex_csr;
    logic [3:0]  ex_alu_ctrl;

    logic [1:0]  forward_a, forward_b;
    logic [31:0] alu_in_a, alu_a, alu_b;
    logic [31:0] forwarded_rs2_data;
    logic [31:0] alu_result;
    logic        alu_zero;
    logic [31:0] ex_result, ex_target;
    logic        ex_branch_cond, ex_take_branch, ex_redirect;

    // ---------------------------------------------------------------- MEM/WB
    logic [31:0] mem_pc, mem_alu_result, mem_rs2_data;
    logic [4:0]  mem_rd_addr;
    logic [2:0]  mem_funct3;
    logic        mem_reg_write, mem_mem_to_reg, mem_mem_write, mem_jump, mem_jalr;

    logic [31:0] wb_pc, wb_alu_result, wb_read_data, wb_write_data;
    logic [4:0]  wb_rd_addr;
    logic        wb_reg_write, wb_mem_to_reg, wb_jump, wb_jalr;

    // --------------------------------------------------------------- Hazards
    logic        hazard_stall, hazard_flush_if, hazard_flush_id_ex;
    logic        flush_if_id, flush_id_ex;
    logic        load_use;

    // ------------------------------------------------------------------ CSR
    logic [31:0] csr_rdata, csr_wval;
    logic [11:0] csr_addr;
    logic [31:0] csr_src;
    logic        csr_src_nonzero, csr_we;
    logic        csr_irq_req, trap_ack, id_mret, id_mret_go;
    logic [31:0] csr_trap_addr, csr_return_pc;

    // ------------------------------------------------------------------ AXI
    logic [31:0] mem_load_data;
    logic [31:0] mem_store_wdata;
    logic [3:0]  mem_store_wstrb;
    logic [7:0]  load_byte;
    logic [15:0] load_half;
    logic        mem_req, mem_done, mem_stall;

    localparam logic [1:0] AXI_IDLE = 2'd0;
    localparam logic [1:0] AXI_REQ  = 2'd1;
    localparam logic [1:0] AXI_RESP = 2'd2;
    logic [1:0]  axi_state;
    logic        aw_done, w_done;
    logic        aw_hs, w_hs, ar_hs;

    // ================================================================ FETCH
    assign instr_addr = pc_current;

    pc u_pc (
        .clk(clk),
        .reset(reset),
        .en(!mem_stall && !hazard_stall),
        .next_pc(pc_next),
        .pc_out(pc_current)
    );

    always_comb begin
        pc_next = pc_current + 32'd4;
        if (ex_redirect) pc_next = ex_target;
        if (id_mret_go)  pc_next = csr_return_pc;
        if (trap_ack)    pc_next = csr_trap_addr;
    end

    assign flush_if_id = (hazard_flush_if | trap_ack | id_mret_go) & ~mem_stall;
    assign flush_id_ex = (hazard_flush_id_ex | trap_ack | id_mret_go) & ~mem_stall;

    pipe_if_id u_pipe_if_id (
        .clk(clk),
        .reset(reset),
        .stall(mem_stall | hazard_stall),
        .flush(flush_if_id),
        .if_pc(pc_current),
        .if_instr(instr_data),
        .id_valid(id_valid),
        .id_pc(id_pc),
        .id_instr(id_instr)
    );

    // =================================================================== ID
    ctrl u_ctrl (
        .opcode(id_instr[6:0]),
        .funct3(id_instr[14:12]),
        .funct7_5(id_instr[30]),
        .reg_write(id_reg_write),
        .alu_ctrl(id_alu_ctrl),
        .alu_src(id_alu_src),
        .mem_write(id_mem_write),
        .mem_to_reg(id_mem_to_reg),
        .branch(id_branch),
        .jump(id_jump),
        .jalr(id_jalr),
        .lui(id_lui),
        .auipc(id_auipc),
        .csr(id_csr)
    );

    imm_ext u_imm_ext (
        .instr(id_instr),
        .imm_out(id_imm)
    );

    logic [31:0] rf_read1, rf_read2;

    regfile u_regfile (
        .clk(clk),
        .we(wb_reg_write),
        .rs1(id_instr[19:15]),
        .rs2(id_instr[24:20]),
        .rd(wb_rd_addr),
        .write_data(wb_write_data),
        .read_data1(rf_read1),
        .read_data2(rf_read2)
    );

    // Decode-stage writeback bypass (write-first register file behaviour).
    assign id_rs1_data = (wb_reg_write && (wb_rd_addr != 5'd0) &&
                          (wb_rd_addr == id_instr[19:15])) ? wb_write_data : rf_read1;
    assign id_rs2_data = (wb_reg_write && (wb_rd_addr != 5'd0) &&
                          (wb_rd_addr == id_instr[24:20])) ? wb_write_data : rf_read2;

    assign id_mret = id_valid && (id_instr == 32'h3020_0073);

    pipe_id_ex u_pipe_id_ex (
        .clk(clk),
        .reset(reset),
        .stall(mem_stall),
        .flush(flush_id_ex),
        .id_pc(id_pc),
        .id_rs1_data(id_rs1_data),
        .id_rs2_data(id_rs2_data),
        .id_imm(id_imm),
        .id_rd_addr(id_instr[11:7]),
        .id_rs1_addr(id_instr[19:15]),
        .id_rs2_addr(id_instr[24:20]),
        .id_funct3(id_instr[14:12]),
        .id_reg_write(id_reg_write),
        .id_mem_to_reg(id_mem_to_reg),
        .id_mem_write(id_mem_write),
        .id_branch(id_branch),
        .id_jump(id_jump),
        .id_jalr(id_jalr),
        .id_alu_src(id_alu_src),
        .id_lui(id_lui),
        .id_auipc(id_auipc),
        .id_csr(id_csr),
        .id_alu_ctrl(id_alu_ctrl),
        .ex_pc(ex_pc),
        .ex_rs1_data(ex_rs1_data),
        .ex_rs2_data(ex_rs2_data),
        .ex_imm(ex_imm),
        .ex_rd_addr(ex_rd_addr),
        .ex_rs1_addr(ex_rs1_addr),
        .ex_rs2_addr(ex_rs2_addr),
        .ex_funct3(ex_funct3),
        .ex_reg_write(ex_reg_write),
        .ex_mem_to_reg(ex_mem_to_reg),
        .ex_mem_write(ex_mem_write),
        .ex_branch(ex_branch),
        .ex_jump(ex_jump),
        .ex_jalr(ex_jalr),
        .ex_alu_src(ex_alu_src),
        .ex_lui(ex_lui),
        .ex_auipc(ex_auipc),
        .ex_csr(ex_csr),
        .ex_alu_ctrl(ex_alu_ctrl)
    );

    // =================================================================== EX
    forwarding_unit u_fwd (
        .ex_rs1_addr(ex_rs1_addr),
        .ex_rs2_addr(ex_rs2_addr),
        .mem_reg_write(mem_reg_write),
        .mem_rd_addr(mem_rd_addr),
        .wb_reg_write(wb_reg_write),
        .wb_rd_addr(wb_rd_addr),
        .forward_a(forward_a),
        .forward_b(forward_b)
    );

    hazard_unit u_hazard (
        .id_rs1_addr(id_instr[19:15]),
        .id_rs2_addr(id_instr[24:20]),
        .ex_mem_to_reg(ex_mem_to_reg),
        .ex_rd_addr(ex_rd_addr),
        .ex_take_branch(ex_take_branch),
        .stall(hazard_stall),
        .flush_if_id(hazard_flush_if),
        .flush_id_ex(hazard_flush_id_ex)
    );

    assign load_use = hazard_stall;

    assign alu_in_a = (forward_a == 2'b10) ? mem_alu_result :
                      (forward_a == 2'b01) ? wb_write_data :
                                             ex_rs1_data;

    assign forwarded_rs2_data = (forward_b == 2'b10) ? mem_alu_result :
                                (forward_b == 2'b01) ? wb_write_data :
                                                       ex_rs2_data;

    // LUI and AUIPC share the ALU adder: LUI uses 0 + imm, AUIPC uses pc + imm.
    assign alu_a = ex_auipc ? ex_pc : (ex_lui ? 32'd0 : alu_in_a);
    assign alu_b = ex_alu_src ? ex_imm : forwarded_rs2_data;

    // Branch/jump target: JALR is (rs1 + imm) & ~1, everything else pc + imm.
    assign ex_target = ex_jalr ? ((alu_in_a + ex_imm) & 32'hFFFF_FFFE) :
                                 (ex_pc + ex_imm);

    always_comb begin
        case (ex_funct3)
            3'b000: ex_branch_cond = alu_zero;                              // BEQ
            3'b001: ex_branch_cond = ~alu_zero;                             // BNE
            3'b100: ex_branch_cond = ($signed(alu_in_a) < $signed(forwarded_rs2_data));  // BLT
            3'b101: ex_branch_cond = ($signed(alu_in_a) >= $signed(forwarded_rs2_data)); // BGE
            3'b110: ex_branch_cond = (alu_in_a < forwarded_rs2_data);       // BLTU
            3'b111: ex_branch_cond = (alu_in_a >= forwarded_rs2_data);      // BGEU
            default: ex_branch_cond = 1'b0;
        endcase
    end

    assign ex_take_branch = ex_jump | ex_jalr | (ex_branch & ex_branch_cond);
    assign ex_redirect    = ex_take_branch & ~mem_stall;

    alu u_alu (
        .a(alu_a),
        .b(alu_b),
        .alu_ctrl(ex_alu_ctrl),
        .result(alu_result),
        .zero(alu_zero)
    );

    // CSR access is performed from the EX stage.
    assign csr_addr        = ex_imm[11:0];
    assign csr_src         = ex_funct3[2] ? {27'b0, ex_rs1_addr} : alu_in_a;
    assign csr_src_nonzero = (ex_rs1_addr != 5'd0);
    assign csr_we          = ex_csr && !mem_stall && !trap_ack &&
                             ((ex_funct3[1:0] == 2'b01) || csr_src_nonzero);

    always_comb begin
        case (ex_funct3[1:0])
            2'b01:   csr_wval = csr_src;
            2'b10:   csr_wval = csr_rdata | csr_src;
            2'b11:   csr_wval = csr_rdata & ~csr_src;
            default: csr_wval = csr_src;
        endcase
    end

    assign ex_result = ex_csr ? csr_rdata : alu_result;

    assign id_mret_go = id_mret && !mem_stall && !load_use && !ex_redirect;
    assign trap_ack   = csr_irq_req && id_valid && !mem_stall && !load_use &&
                        !ex_redirect && !id_mret && !ex_csr;

    csr u_csr (
        .clk(clk),
        .reset(reset),
        .ext_irq(ext_irq),
        .current_pc(id_pc),
        .addr(csr_addr),
        .wdata(csr_wval),
        .we(csr_we),
        .trap_ack(trap_ack),
        .mret(id_mret_go),
        .rdata(csr_rdata),
        .irq_req(csr_irq_req),
        .trap_addr(csr_trap_addr),
        .return_pc(csr_return_pc)
    );

    pipe_ex_mem u_pipe_ex_mem (
        .clk(clk),
        .reset(reset),
        .stall(mem_stall),
        .ex_pc(ex_pc),
        .ex_alu_result(ex_result),
        .ex_rs2_data(forwarded_rs2_data),
        .ex_rd_addr(ex_rd_addr),
        .ex_funct3(ex_funct3),
        .ex_reg_write(ex_reg_write),
        .ex_mem_to_reg(ex_mem_to_reg),
        .ex_mem_write(ex_mem_write),
        .ex_jump(ex_jump),
        .ex_jalr(ex_jalr),
        .mem_pc(mem_pc),
        .mem_alu_result(mem_alu_result),
        .mem_rs2_data(mem_rs2_data),
        .mem_rd_addr(mem_rd_addr),
        .mem_funct3(mem_funct3),
        .mem_reg_write(mem_reg_write),
        .mem_mem_to_reg(mem_mem_to_reg),
        .mem_mem_write(mem_mem_write),
        .mem_jump(mem_jump),
        .mem_jalr(mem_jalr)
    );

    // ================================================================== MEM
    assign mem_req = mem_mem_to_reg | mem_mem_write;

    // Load byte/halfword extraction.
    always_comb begin
        case (mem_alu_result[1:0])
            2'b00:   load_byte = m_axi.rdata[7:0];
            2'b01:   load_byte = m_axi.rdata[15:8];
            2'b10:   load_byte = m_axi.rdata[23:16];
            default: load_byte = m_axi.rdata[31:24];
        endcase
        load_half = mem_alu_result[1] ? m_axi.rdata[31:16] : m_axi.rdata[15:0];
    end

    always_comb begin
        case (mem_funct3)
            3'b000:  mem_load_data = {{24{load_byte[7]}}, load_byte};  // LB
            3'b001:  mem_load_data = {{16{load_half[15]}}, load_half}; // LH
            3'b100:  mem_load_data = {24'b0, load_byte};               // LBU
            3'b101:  mem_load_data = {16'b0, load_half};               // LHU
            default: mem_load_data = m_axi.rdata;                      // LW
        endcase
    end

    // Store data/strobe generation.
    always_comb begin
        mem_store_wstrb = 4'b1111;
        mem_store_wdata = mem_rs2_data;
        case (mem_funct3)
            3'b000: begin // SB
                case (mem_alu_result[1:0])
                    2'b00: begin
                        mem_store_wstrb = 4'b0001;
                        mem_store_wdata = {24'b0, mem_rs2_data[7:0]};
                    end
                    2'b01: begin
                        mem_store_wstrb = 4'b0010;
                        mem_store_wdata = {16'b0, mem_rs2_data[7:0], 8'b0};
                    end
                    2'b10: begin
                        mem_store_wstrb = 4'b0100;
                        mem_store_wdata = {8'b0, mem_rs2_data[7:0], 16'b0};
                    end
                    default: begin
                        mem_store_wstrb = 4'b1000;
                        mem_store_wdata = {mem_rs2_data[7:0], 24'b0};
                    end
                endcase
            end
            3'b001: begin // SH
                if (mem_alu_result[1]) begin
                    mem_store_wstrb = 4'b1100;
                    mem_store_wdata = {mem_rs2_data[15:0], 16'b0};
                end else begin
                    mem_store_wstrb = 4'b0011;
                    mem_store_wdata = {16'b0, mem_rs2_data[15:0]};
                end
            end
            default: begin // SW
                mem_store_wstrb = 4'b1111;
                mem_store_wdata = mem_rs2_data;
            end
        endcase
    end

    assign aw_hs = m_axi.awvalid && m_axi.awready;
    assign w_hs  = m_axi.wvalid  && m_axi.wready;
    assign ar_hs = m_axi.arvalid && m_axi.arready;

    assign mem_done  = (axi_state == AXI_RESP) &&
                       ((mem_mem_to_reg && m_axi.rvalid && (m_axi.rresp == 2'b00)) ||
                        (mem_mem_write && m_axi.bvalid && (m_axi.bresp == 2'b00)));
    assign mem_stall = mem_req && !mem_done;

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            axi_state    <= AXI_IDLE;
            aw_done      <= 1'b0;
            w_done       <= 1'b0;
            m_axi.awaddr <= 32'b0;
            m_axi.wdata  <= 32'b0;
            m_axi.wstrb  <= 4'b0;
            m_axi.araddr <= 32'b0;
            m_axi.awvalid <= 1'b0;
            m_axi.wvalid  <= 1'b0;
            m_axi.bready  <= 1'b0;
            m_axi.arvalid <= 1'b0;
            m_axi.rready  <= 1'b0;
        end else begin
            case (axi_state)
                AXI_IDLE: begin
                    m_axi.awvalid <= 1'b0;
                    m_axi.wvalid  <= 1'b0;
                    m_axi.bready  <= 1'b0;
                    m_axi.arvalid <= 1'b0;
                    m_axi.rready  <= 1'b0;
                    aw_done       <= 1'b0;
                    w_done        <= 1'b0;
                    if (mem_req) begin
                        if (mem_mem_write) begin
                            m_axi.awaddr <= {mem_alu_result[31:2], 2'b00};
                            m_axi.wdata  <= mem_store_wdata;
                            m_axi.wstrb  <= mem_store_wstrb;
                            m_axi.awvalid <= 1'b1;
                            m_axi.wvalid  <= 1'b1;
                        end else begin
                            m_axi.araddr <= {mem_alu_result[31:2], 2'b00};
                            m_axi.arvalid <= 1'b1;
                        end
                        axi_state <= AXI_REQ;
                    end
                end

                AXI_REQ: begin
                    if (mem_mem_write) begin
                        if (aw_hs) begin
                            m_axi.awvalid <= 1'b0;
                            aw_done <= 1'b1;
                        end
                        if (w_hs) begin
                            m_axi.wvalid <= 1'b0;
                            w_done <= 1'b1;
                        end
                        if ((aw_done || aw_hs) && (w_done || w_hs)) begin
                            m_axi.awvalid <= 1'b0;
                            m_axi.wvalid  <= 1'b0;
                            m_axi.bready  <= 1'b1;
                            axi_state <= AXI_RESP;
                        end
                    end else begin
                        if (ar_hs) begin
                            m_axi.arvalid <= 1'b0;
                            m_axi.rready  <= 1'b1;
                            axi_state <= AXI_RESP;
                        end
                    end
                end

                AXI_RESP: begin
                    if (mem_done) begin
                        m_axi.bready <= 1'b0;
                        m_axi.rready <= 1'b0;
                        axi_state <= AXI_IDLE;
                    end
                end

                default: axi_state <= AXI_IDLE;
            endcase
        end
    end

    pipe_mem_wb u_pipe_mem_wb (
        .clk(clk),
        .reset(reset),
        .stall(mem_stall),
        .mem_pc(mem_pc),
        .mem_alu_result(mem_alu_result),
        .mem_read_data(mem_load_data),
        .mem_rd_addr(mem_rd_addr),
        .mem_reg_write(mem_reg_write),
        .mem_mem_to_reg(mem_mem_to_reg),
        .mem_jump(mem_jump),
        .mem_jalr(mem_jalr),
        .wb_pc(wb_pc),
        .wb_alu_result(wb_alu_result),
        .wb_read_data(wb_read_data),
        .wb_rd_addr(wb_rd_addr),
        .wb_reg_write(wb_reg_write),
        .wb_mem_to_reg(wb_mem_to_reg),
        .wb_jump(wb_jump),
        .wb_jalr(wb_jalr)
    );

    // =================================================================== WB
    assign wb_write_data = (wb_jump | wb_jalr) ? (wb_pc + 32'd4) :
                           wb_mem_to_reg       ? wb_read_data :
                                                 wb_alu_result;
endmodule
