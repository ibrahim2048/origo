`timescale 1ns / 1ps

// EX-stage operand forwarding from MEM and WB stages.
// 2'b00: register file value, 2'b01: WB value, 2'b10: MEM ALU result.
module forwarding_unit (
    input  logic [4:0] ex_rs1_addr,
    input  logic [4:0] ex_rs2_addr,

    input  logic       mem_reg_write,
    input  logic [4:0] mem_rd_addr,

    input  logic       wb_reg_write,
    input  logic [4:0] wb_rd_addr,

    output logic [1:0] forward_a,
    output logic [1:0] forward_b
);
    always_comb begin
        if (mem_reg_write && (mem_rd_addr != 5'd0) && (mem_rd_addr == ex_rs1_addr))
            forward_a = 2'b10;
        else if (wb_reg_write && (wb_rd_addr != 5'd0) && (wb_rd_addr == ex_rs1_addr))
            forward_a = 2'b01;
        else
            forward_a = 2'b00;

        if (mem_reg_write && (mem_rd_addr != 5'd0) && (mem_rd_addr == ex_rs2_addr))
            forward_b = 2'b10;
        else if (wb_reg_write && (wb_rd_addr != 5'd0) && (wb_rd_addr == ex_rs2_addr))
            forward_b = 2'b01;
        else
            forward_b = 2'b00;
    end
endmodule
