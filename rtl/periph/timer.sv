`timescale 1ns / 1ps

// Free-running periodic timer. irq is asserted for one clock per period.
module timer #(
    parameter int LIMIT = 150
) (
    input  logic        clk,
    input  logic        reset,
    output logic        irq,
    output logic [31:0] count
);
    logic [31:0] counter;

    assign count = counter;

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            counter <= 32'd0;
            irq     <= 1'b0;
        end else begin
            if (counter >= (LIMIT - 1)) begin
                counter <= 32'd0;
                irq     <= 1'b1;
            end else begin
                counter <= counter + 32'd1;
                irq     <= 1'b0;
            end
        end
    end
endmodule
