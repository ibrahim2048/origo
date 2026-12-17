`timescale 1ns / 1ps

module imm_ext (
    input  logic [31:0] instr, 
    output logic [31:0] imm_out      
);

    always_comb begin
        imm_out = { {20{instr[31]}}, instr[31:20] };
    end

endmodule