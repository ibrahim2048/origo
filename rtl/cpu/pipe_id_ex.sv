`timescale 1ns / 1ps

module pipe_id_ex (
    input  logic        clk,
    input  logic        reset,
    input  logic        flush_id_ex, // YENİ: Sifon (Bubble eklemek için)

    // Girdiler
    input  logic [31:0] id_pc, id_rs1_data, id_rs2_data, id_imm,

    input  logic [4:0]  id_rd_addr, id_rs1_addr, id_rs2_addr,

    input  logic        id_reg_write, id_mem_to_reg, id_mem_write, id_branch, 
    input  logic        id_jump, id_jalr, id_alu_src,

    input  logic [3:0]  id_alu_ctrl,

    // Çıktılar
    output logic [31:0] ex_pc, ex_rs1_data, ex_rs2_data, ex_imm,
    output logic [4:0]  ex_rd_addr, ex_rs1_addr, ex_rs2_addr,
    output logic        ex_reg_write, ex_mem_to_reg, ex_mem_write, ex_branch,
    output logic        ex_jump, ex_jalr, ex_alu_src,
    output logic [3:0]  ex_alu_ctrl
);

always_ff @(posedge clk or posedge reset) begin
        if (reset) begin // SADECE Donanımsal Asenkron Reset
            ex_reg_write <= 0; ex_mem_write <= 0; ex_branch <= 0; ex_jump <= 0;
            ex_mem_to_reg <= 0; ex_jalr <= 0; ex_alu_src <= 0; ex_alu_ctrl <= 0;
            ex_pc <= 0; ex_rs1_data <= 0; ex_rs2_data <= 0; ex_imm <= 0; 
            ex_rd_addr <= 0; ex_rs1_addr <= 0; ex_rs2_addr <= 0;
        end else if (flush_id_ex) begin // Senkron Temizleme (Sifon)
            ex_reg_write <= 0; ex_mem_write <= 0; ex_branch <= 0; ex_jump <= 0;
            ex_mem_to_reg <= 0; ex_jalr <= 0; ex_alu_src <= 0; ex_alu_ctrl <= 0;
            ex_pc <= 0; ex_rs1_data <= 0; ex_rs2_data <= 0; ex_imm <= 0; 
            ex_rd_addr <= 0; ex_rs1_addr <= 0; ex_rs2_addr <= 0;
        end else begin
            ex_pc <= id_pc; ex_rs1_data <= id_rs1_data; ex_rs2_data <= id_rs2_data;
            ex_imm <= id_imm; ex_rd_addr <= id_rd_addr;
            ex_rs1_addr <= id_rs1_addr; ex_rs2_addr <= id_rs2_addr;
            
            ex_reg_write <= id_reg_write; ex_mem_to_reg <= id_mem_to_reg; ex_mem_write <= id_mem_write;
            ex_branch <= id_branch; ex_jump <= id_jump; ex_jalr <= id_jalr;
            ex_alu_src <= id_alu_src; ex_alu_ctrl <= id_alu_ctrl;
        end
    end
endmodule