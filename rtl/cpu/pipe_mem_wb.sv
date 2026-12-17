`timescale 1ns / 1ps

module pipe_mem_wb (
    input  logic        clk,
    input  logic        reset,

    // GİRDİLER (MEM - Hafıza Aşamasından Gelenler)
    input  logic [31:0] mem_pc,           // Zıplama yapıldıysa PC+4'ü yazmak için
    input  logic [31:0] mem_alu_result,   // ALU'dan gelen sonuç (RAM'i es geçenler)
    input  logic [31:0] mem_read_data,    // RAM'den (AXI otoyolundan) okunan veri
    input  logic [4:0]  mem_rd_addr,      // Hedef çekmece adresi

    // Kontrol Sinyalleri
    input  logic        mem_reg_write,
    input  logic        mem_mem_to_reg,
    input  logic        mem_jump,
    input  logic        mem_jalr,

    // ÇIKTILAR (WB - Geri Yazma Aşamasına Gidenler)
    output logic [31:0] wb_pc,
    output logic [31:0] wb_alu_result,
    output logic [31:0] wb_read_data,
    output logic [4:0]  wb_rd_addr,

    output logic        wb_reg_write,
    output logic        wb_mem_to_reg,
    output logic        wb_jump,
    output logic        wb_jalr
);

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            wb_reg_write  <= 1'b0;
            wb_mem_to_reg <= 1'b0;
            wb_jump       <= 1'b0;
            wb_jalr       <= 1'b0;
            
            wb_pc         <= 32'b0;
            wb_alu_result <= 32'b0;
            wb_read_data  <= 32'b0;
            wb_rd_addr    <= 5'b0;
        end else begin
            wb_pc         <= mem_pc;
            wb_alu_result <= mem_alu_result;
            wb_read_data  <= mem_read_data;
            wb_rd_addr    <= mem_rd_addr;
            
            wb_reg_write  <= mem_reg_write;
            wb_mem_to_reg <= mem_mem_to_reg;
            wb_jump       <= mem_jump;
            wb_jalr       <= mem_jalr;
        end
    end
endmodule