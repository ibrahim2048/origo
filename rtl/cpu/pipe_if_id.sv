`timescale 1ns / 1ps

module pipe_if_id (
    input  logic        clk,
    input  logic        reset,
    input  logic        stall,
    input  logic        flush,

    input  logic [31:0] if_pc,
    input  logic [31:0] if_instr,

    output logic        id_valid,
    output logic [31:0] id_pc,
    output logic [31:0] id_instr
);
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            id_valid <= 1'b0;
            id_pc    <= 32'b0;
            id_instr <= 32'h0000_0013; // NOP
        end else if (flush) begin
            id_valid <= 1'b0;
            id_pc    <= 32'b0;
            id_instr <= 32'h0000_0013;
        end else if (!stall) begin
            id_valid <= 1'b1;
            id_pc    <= if_pc;
            id_instr <= if_instr;
        end
    end
endmodule
