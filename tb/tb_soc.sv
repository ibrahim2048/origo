`timescale 1ns / 1ps

module tb_soc;
    localparam int UART_DIV = 16;

    logic       clk = 1'b0;
    logic       reset = 1'b1;
    logic [7:0] leds;
    logic       uart_tx_pin;
    logic       uart_rx_pin = 1'b1;

    origo_soc #(
        .UART_DIV(UART_DIV),
        .RAM_WORDS(3072),
        .FW_HEX("build/firmware.hex"),
        .TIMER_LIMIT(2000)
    ) dut (
        .clk(clk),
        .reset(reset),
        .leds(leds),
        .uart_tx_pin(uart_tx_pin),
        .uart_rx_pin(uart_rx_pin)
    );

    always #18.5 clk <= ~clk; // ~27 MHz

    // Simple UART receiver for the testbench.
    integer rx_count = 0;
    reg [7:0] rx_chars [0:7];
    initial begin
        forever begin
            @(negedge uart_tx_pin);
            #(UART_DIV * 37 / 2);
            if (uart_tx_pin !== 1'b0) continue;
            for (int i = 0; i < 8; i++) begin
                #(UART_DIV * 37);
                rx_chars[rx_count][i] = uart_tx_pin;
            end
            #(UART_DIV * 37); // stop bit
            rx_count = rx_count + 1;
        end
    end

    initial begin
        repeat (5) @(posedge clk);
        reset = 1'b0;

        wait (rx_count >= 3);
        #1000;

        if (rx_chars[0] == "O" && rx_chars[1] == "K" && rx_chars[2] == 8'h0A) begin
            $display("UART OK");
        end else begin
            $display("UART FAIL: %02x %02x %02x", rx_chars[0], rx_chars[1], rx_chars[2]);
        end

        if (leds == 8'hA5) begin
            $display("TB PASS");
        end else begin
            $display("TB FAIL: leds=%02x", leds);
        end
        $finish;
    end

    initial begin
        #20_000_000;
        $display("TB TIMEOUT: leds=%02x rx_count=%0d", leds, rx_count);
        $finish;
    end
endmodule
