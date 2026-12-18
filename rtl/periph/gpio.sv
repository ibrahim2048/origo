`timescale 1ns / 1ps

module gpio (
    input  logic        clk,
    input  logic        reset,
    input  logic        we,
    input  logic [7:0]  write_data,
    output logic [7:0]  leds
);
    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            leds <= 8'b0;
        end else if (we) begin
            leds <= write_data;
        end
    end
endmodule
