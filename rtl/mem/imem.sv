`timescale 1ns / 1ps

// Combinational instruction ROM loaded from a hex file.
module imem #(
    parameter int WORDS = 1024,
    parameter     INIT  = "firmware.hex"
) (
    input  logic [31:0] pc,
    output logic [31:0] instr
);
    localparam int AW = $clog2(WORDS);

    logic [31:0] rom [0:WORDS-1];

    initial begin
        for (int i = 0; i < WORDS; i++) begin
            rom[i] = 32'h0000_0013; // NOP
        end
        $readmemh(INIT, rom);
    end

    assign instr = ((pc[31:AW+2] == '0) && (pc[1:0] == 2'b00)) ?
                   rom[pc[AW+1:2]] : 32'h0000_0013;
endmodule
