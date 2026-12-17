`timescale 1ns / 1ps

module timer #(
    parameter LIMIT = 150 // Simülasyon hızlı aksın diye 150 clock vuruşunda bir tetiklenecek
)(
    input  logic clk,
    input  logic reset,
    output logic irq    // İşlemciye gidecek "Acil Durum" kablosu
);
    logic [31:0] counter;

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            counter <= 0;
            irq <= 0;
        end else begin
            if (counter >= LIMIT - 1) begin
                counter <= 0;
                irq <= 1'b1; // Süre doldu, 1 saat vuruşu boyunca hatta elektrik bas!
            end else begin
                counter <= counter + 1;
                irq <= 1'b0; // Susmaya devam et
            end
        end
    end
endmodule