`timescale 1ns / 1ps

module pc (
    input  logic        clk,
    input  logic        reset,
    input  logic        en,
    input  logic [31:0] next_pc,
    output logic [31:0] pc_out
);
    always_ff @(posedge clk or posedge reset) begin
        if (reset)
            pc_out <= 32'b0;
        else if (en)
            pc_out <= next_pc;
    end
endmodule
