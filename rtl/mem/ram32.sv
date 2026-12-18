`timescale 1ns / 1ps

// CPU data memory: single-port BRAM with byte write enables and synchronous
// read. Contents are loaded from INIT (one 32-bit hex word per line).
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

    initial begin
        for (int i = 0; i < WORDS; i++) begin
            mem[i] = 32'd0;
        end
        $readmemh(INIT, mem);
    end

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
