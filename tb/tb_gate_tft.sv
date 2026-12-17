`timescale 1ns / 1ps

// Sentezlenmis (gate-level) netlist icin ILI9341 komut izleyici.
module tb_gate_tft;
    reg clk = 0;
    reg reset = 0;
    always #18.5 clk = ~clk;

    wire [7:0] leds;
    wire uart_tx_pin, tft_cs, tft_dc, tft_res, tft_mosi, tft_sck;

    soc dut (
        .clk(clk), .reset(reset), .leds(leds), .uart_tx_pin(uart_tx_pin),
        .tft_cs(tft_cs), .tft_dc(tft_dc), .tft_res(tft_res),
        .tft_mosi(tft_mosi), .tft_sck(tft_sck)
    );

    reg [7:0] sh;
    integer nbits = 0;
    integer pix = 0;
    integer ncmd = 0;
    reg in_ramwr = 0;
    reg have_hi = 0;
    reg [7:0] b;
    reg [15:0] px;
    integer red = 0, navy = 0, white_px = 0, other = 0;
    reg [7:0] hi;

    always @(posedge tft_sck) begin
        if (!tft_cs) begin
            sh = {sh[6:0], tft_mosi};
            nbits = nbits + 1;
            if (nbits == 8) begin
                nbits = 0;
                b = sh;
                if (tft_dc == 1'b0) begin
                    ncmd = ncmd + 1;
                    $display("[%0d us] CMD 0x%02h", $time/1000, b);
                    in_ramwr = (b == 8'h2C);
                    if (b == 8'h2C) begin pix = 0; have_hi = 0; end
                end else if (in_ramwr) begin
                    if (have_hi) begin
                        px = {hi, b};
                        pix = pix + 1;
                        have_hi = 0;
                        if (px == 16'hFFFF) white_px = white_px + 1;
                        else if (px == 16'hFD20) red = red + 1;
                        else if (px[15:11] == 5'd0 && px[10:8] == 3'd0) navy = navy + 1;
                        else other = other + 1;
                    end else begin
                        hi = b; have_hi = 1;
                    end
                end
            end
        end
    end

    always @(tft_res) $display("[%0d us] tft_res=%b", $time/1000, tft_res);
    always @(leds) $display("[%0d us] leds=%b", $time/1000, leds);

    initial begin
        wait (pix == 76800);
        #1000;
        $display("GATE-LEVEL OK: cmds=%0d pixels=%0d (beyaz=%0d turuncu=%0d lacivert=%0d diger=%0d)",
                 ncmd, pix, white_px, red, navy, other);
        $finish;
    end

    initial begin
        #2_000_000_000;
        $display("TIMEOUT pix=%0d ncmd=%0d", pix, ncmd);
        $finish;
    end
endmodule
