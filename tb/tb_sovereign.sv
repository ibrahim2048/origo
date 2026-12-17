`timescale 1ns / 1ps

module tb_sovereign();
    reg clk;
    reg reset;
    wire [7:0] leds;
    wire uart_tx_pin;
    wire uart_rx_pin;

    initial begin
        clk = 0;
        forever #18.5 clk = ~clk;
    end

    initial begin
        reset = 1;
        #100 reset = 0;
    end

    soc uut (
        .clk(clk),
        .reset(reset),
        .leds(leds),
        .uart_tx_pin(uart_tx_pin),
        .uart_rx_pin(uart_rx_pin)
    );

    initial begin
        #10000000; 
        $display("\nSimulation Finished.");
        $finish;
    end

endmodule
