`timescale 1ns / 1ps

// CPU kod+veri bellegi: tek portlu, senkron okumali, bayt yazma izinli BRAM.
// Icerigi sentezde (ve simulasyonda) INIT dosyasindan yuklenir; dosya her
// satirda bir 32-bit kelime (hex) olmak uzere tam WORDS satir olmalidir
// (tools/bin2hex.py bunu uretir). Gowin BSRAM 36-bit genislikte 4 bayt
// seridi olarak eslenir (Yosys: byte 9 / wrbe_separate).
module ram32 #(
    parameter int WORDS = 3072,
    parameter     INIT  = "firmware.hex"
) (
    input  logic                     clk,
    input  logic                     en,
    input  logic [3:0]               wstrb,
    input  logic [$clog2(WORDS)-1:0] addr,
    input  logic [31:0]              wdata,
    output logic [31:0]              rdata
);
    logic [31:0] mem [0:WORDS-1];

    initial $readmemh(INIT, mem);

    always_ff @(posedge clk) begin
        if (en) begin
            if (wstrb[0]) mem[addr][7:0]   <= wdata[7:0];
            if (wstrb[1]) mem[addr][15:8]  <= wdata[15:8];
            if (wstrb[2]) mem[addr][23:16] <= wdata[23:16];
            if (wstrb[3]) mem[addr][31:24] <= wdata[31:24];
            rdata <= mem[addr];
        end
    end
endmodule
