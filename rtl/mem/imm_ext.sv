`timescale 1ns / 1ps

// RV32I immediate generator: I, S, B, U and J formats.
module imm_ext (
    input  logic [31:0] instr,
    output logic [31:0] imm_out
);
    always_comb begin
        case (instr[6:0])
            7'b0100011: // S-type (store)
                imm_out = {{20{instr[31]}}, instr[31:25], instr[11:7]};
            7'b1100011: // B-type (branch)
                imm_out = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8], 1'b0};
            7'b0110111, // U-type (LUI)
            7'b0010111: // U-type (AUIPC)
                imm_out = {instr[31:12], 12'b0};
            7'b1101111: // J-type (JAL)
                imm_out = {{11{instr[31]}}, instr[31], instr[19:12], instr[20], instr[30:21], 1'b0};
            default:    // I-type (OP-IMM, LOAD, JALR, CSR, ...)
                imm_out = {{20{instr[31]}}, instr[31:20]};
        endcase
    end
endmodule
