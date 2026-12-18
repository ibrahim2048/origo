`timescale 1ns / 1ps

module pipe_id_ex (
    input  logic        clk,
    input  logic        reset,
    input  logic        stall,
    input  logic        flush,

    input  logic [31:0] id_pc,
    input  logic [31:0] id_rs1_data,
    input  logic [31:0] id_rs2_data,
    input  logic [31:0] id_imm,
    input  logic [4:0]  id_rd_addr,
    input  logic [4:0]  id_rs1_addr,
    input  logic [4:0]  id_rs2_addr,
    input  logic [2:0]  id_funct3,
    input  logic        id_reg_write,
    input  logic        id_mem_to_reg,
    input  logic        id_mem_write,
    input  logic        id_branch,
    input  logic        id_jump,
    input  logic        id_jalr,
    input  logic        id_alu_src,
    input  logic        id_lui,
    input  logic        id_auipc,
    input  logic        id_csr,
    input  logic [3:0]  id_alu_ctrl,

    output logic [31:0] ex_pc,
    output logic [31:0] ex_rs1_data,
    output logic [31:0] ex_rs2_data,
    output logic [31:0] ex_imm,
    output logic [4:0]  ex_rd_addr,
    output logic [4:0]  ex_rs1_addr,
    output logic [4:0]  ex_rs2_addr,
    output logic [2:0]  ex_funct3,
    output logic        ex_reg_write,
    output logic        ex_mem_to_reg,
    output logic        ex_mem_write,
    output logic        ex_branch,
    output logic        ex_jump,
    output logic        ex_jalr,
    output logic        ex_alu_src,
    output logic        ex_lui,
    output logic        ex_auipc,
    output logic        ex_csr,
    output logic [3:0]  ex_alu_ctrl
);
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            ex_reg_write  <= 1'b0;
            ex_mem_to_reg <= 1'b0;
            ex_mem_write  <= 1'b0;
            ex_branch     <= 1'b0;
            ex_jump       <= 1'b0;
            ex_jalr       <= 1'b0;
            ex_alu_src    <= 1'b0;
            ex_lui        <= 1'b0;
            ex_auipc      <= 1'b0;
            ex_csr        <= 1'b0;
            ex_alu_ctrl   <= 4'b0000;
            ex_pc         <= 32'b0;
            ex_rs1_data   <= 32'b0;
            ex_rs2_data   <= 32'b0;
            ex_imm        <= 32'b0;
            ex_rd_addr    <= 5'b0;
            ex_rs1_addr   <= 5'b0;
            ex_rs2_addr   <= 5'b0;
            ex_funct3     <= 3'b0;
        end else if (stall) begin
            // Freeze the register while the MEM stage owns the bus.
        end else if (flush) begin
            ex_reg_write  <= 1'b0;
            ex_mem_to_reg <= 1'b0;
            ex_mem_write  <= 1'b0;
            ex_branch     <= 1'b0;
            ex_jump       <= 1'b0;
            ex_jalr       <= 1'b0;
            ex_alu_src    <= 1'b0;
            ex_lui        <= 1'b0;
            ex_auipc      <= 1'b0;
            ex_csr        <= 1'b0;
            ex_alu_ctrl   <= 4'b0000;
            ex_pc         <= 32'b0;
            ex_rs1_data   <= 32'b0;
            ex_rs2_data   <= 32'b0;
            ex_imm        <= 32'b0;
            ex_rd_addr    <= 5'b0;
            ex_rs1_addr   <= 5'b0;
            ex_rs2_addr   <= 5'b0;
            ex_funct3     <= 3'b0;
        end else begin
            ex_pc         <= id_pc;
            ex_rs1_data   <= id_rs1_data;
            ex_rs2_data   <= id_rs2_data;
            ex_imm        <= id_imm;
            ex_rd_addr    <= id_rd_addr;
            ex_rs1_addr   <= id_rs1_addr;
            ex_rs2_addr   <= id_rs2_addr;
            ex_funct3     <= id_funct3;
            ex_reg_write  <= id_reg_write;
            ex_mem_to_reg <= id_mem_to_reg;
            ex_mem_write  <= id_mem_write;
            ex_branch     <= id_branch;
            ex_jump       <= id_jump;
            ex_jalr       <= id_jalr;
            ex_alu_src    <= id_alu_src;
            ex_lui        <= id_lui;
            ex_auipc      <= id_auipc;
            ex_csr        <= id_csr;
            ex_alu_ctrl   <= id_alu_ctrl;
        end
    end
endmodule
