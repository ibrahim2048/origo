`timescale 1ns / 1ps

module pipe_ex_mem (
    input  logic        clk,
    input  logic        reset,

    // GİRDİLER (EX - Execute Aşamasından Gelenler)
    input  logic [31:0] ex_pc,            // JAL/JALR geri dönüş adresi için lazım
    input  logic [31:0] ex_alu_result,    // ALU'nun hesapladığı sonuç (veya RAM adresi)
    input  logic [31:0] ex_rs2_data,      // RAM'e yazılacak ham veri
    input  logic [4:0]  ex_rd_addr,       // Hedef çekmece adresi
    input  logic        ex_zero,          // ALU "Sonuç Sıfır" bayrağı (Branch için)
    input  logic [31:0] ex_pc_target,     // Zıplanacak hedef adres

    // Kontrol Sinyalleri
    input  logic        ex_reg_write,
    input  logic        ex_mem_to_reg,
    input  logic        ex_mem_write,
    input  logic        ex_branch,
    input  logic        ex_jump,
    input  logic        ex_jalr,

    // ÇIKTILAR (MEM - Hafıza Aşamasına Gidenler)
    output logic [31:0] mem_pc,
    output logic [31:0] mem_alu_result,
    output logic [31:0] mem_rs2_data,
    output logic [4:0]  mem_rd_addr,
    output logic        mem_zero,
    output logic [31:0] mem_pc_target,

    output logic        mem_reg_write,
    output logic        mem_mem_to_reg,
    output logic        mem_mem_write,
    output logic        mem_branch,
    output logic        mem_jump,
    output logic        mem_jalr
);

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            mem_reg_write  <= 1'b0;
            mem_mem_write  <= 1'b0;
            mem_branch     <= 1'b0;
            mem_jump       <= 1'b0;
            mem_mem_to_reg <= 1'b0;
            mem_jalr       <= 1'b0;
            mem_zero       <= 1'b0;
            
            mem_pc         <= 32'b0;
            mem_alu_result <= 32'b0;
            mem_rs2_data   <= 32'b0;
            mem_rd_addr    <= 5'b0;
            mem_pc_target  <= 32'b0;
        end else begin
            mem_pc         <= ex_pc;
            mem_alu_result <= ex_alu_result;
            mem_rs2_data   <= ex_rs2_data;
            mem_rd_addr    <= ex_rd_addr;
            mem_zero       <= ex_zero;
            mem_pc_target  <= ex_pc_target;
            
            mem_reg_write  <= ex_reg_write;
            mem_mem_to_reg <= ex_mem_to_reg;
            mem_mem_write  <= ex_mem_write;
            mem_branch     <= ex_branch;
            mem_jump       <= ex_jump;
            mem_jalr       <= ex_jalr;
        end
    end
endmodule