`timescale 1ns / 1ps

// RV32I (+ Zicsr control bits) instruction decoder.
module ctrl (
    input  logic [6:0] opcode,
    input  logic [2:0] funct3,
    input  logic       funct7_5,

    output logic       reg_write,
    output logic [3:0] alu_ctrl,
    output logic       alu_src,
    output logic       mem_write,
    output logic       mem_to_reg,
    output logic       branch,
    output logic       jump,
    output logic       jalr,
    output logic       lui,
    output logic       auipc,
    output logic       csr
);
    localparam logic [3:0] ALU_ADD  = 4'b0000;
    localparam logic [3:0] ALU_SUB  = 4'b1000;
    localparam logic [3:0] ALU_SLL  = 4'b0001;
    localparam logic [3:0] ALU_SLT  = 4'b0010;
    localparam logic [3:0] ALU_SLTU = 4'b0011;
    localparam logic [3:0] ALU_XOR  = 4'b0100;
    localparam logic [3:0] ALU_SRL  = 4'b0101;
    localparam logic [3:0] ALU_SRA  = 4'b1101;
    localparam logic [3:0] ALU_OR   = 4'b0110;
    localparam logic [3:0] ALU_AND  = 4'b0111;

    always_comb begin
        reg_write  = 1'b0;
        alu_ctrl   = ALU_ADD;
        alu_src    = 1'b0;
        mem_write  = 1'b0;
        mem_to_reg = 1'b0;
        branch     = 1'b0;
        jump       = 1'b0;
        jalr       = 1'b0;
        lui        = 1'b0;
        auipc      = 1'b0;
        csr        = 1'b0;

        case (opcode)
            7'b0110011: begin // R-type
                reg_write = 1'b1;
                case (funct3)
                    3'b000: alu_ctrl = funct7_5 ? ALU_SUB : ALU_ADD;
                    3'b001: alu_ctrl = ALU_SLL;
                    3'b010: alu_ctrl = ALU_SLT;
                    3'b011: alu_ctrl = ALU_SLTU;
                    3'b100: alu_ctrl = ALU_XOR;
                    3'b101: alu_ctrl = funct7_5 ? ALU_SRA : ALU_SRL;
                    3'b110: alu_ctrl = ALU_OR;
                    3'b111: alu_ctrl = ALU_AND;
                endcase
            end

            7'b0010011: begin // OP-IMM
                reg_write = 1'b1;
                alu_src   = 1'b1;
                case (funct3)
                    3'b000: alu_ctrl = ALU_ADD;
                    3'b001: alu_ctrl = ALU_SLL;
                    3'b010: alu_ctrl = ALU_SLT;
                    3'b011: alu_ctrl = ALU_SLTU;
                    3'b100: alu_ctrl = ALU_XOR;
                    3'b101: alu_ctrl = funct7_5 ? ALU_SRA : ALU_SRL;
                    3'b110: alu_ctrl = ALU_OR;
                    3'b111: alu_ctrl = ALU_AND;
                endcase
            end

            7'b0000011: begin // LOAD (lb/lh/lw/lbu/lhu)
                reg_write  = 1'b1;
                alu_src    = 1'b1;
                mem_to_reg = 1'b1;
                alu_ctrl   = ALU_ADD;
            end

            7'b0100011: begin // STORE (sb/sh/sw)
                alu_src   = 1'b1;
                mem_write = 1'b1;
                alu_ctrl  = ALU_ADD;
            end

            7'b1100011: begin // BRANCH
                branch   = 1'b1;
                alu_ctrl = ALU_SUB; // ALU zero flag is used for BEQ/BNE
            end

            7'b1101111: begin // JAL
                jump      = 1'b1;
                reg_write = 1'b1;
            end

            7'b1100111: begin // JALR
                jalr      = 1'b1;
                reg_write = 1'b1;
                alu_src   = 1'b1;
                alu_ctrl  = ALU_ADD;
            end

            7'b0110111: begin // LUI
                lui       = 1'b1;
                reg_write = 1'b1;
                alu_src   = 1'b1;
                alu_ctrl  = ALU_ADD;
            end

            7'b0010111: begin // AUIPC
                auipc     = 1'b1;
                reg_write = 1'b1;
                alu_src   = 1'b1;
                alu_ctrl  = ALU_ADD;
            end

            7'b1110011: begin // SYSTEM / CSR
                if (funct3 != 3'b000) begin
                    csr       = 1'b1;
                    reg_write = 1'b1;
                    alu_src   = 1'b1;
                    alu_ctrl  = ALU_ADD;
                end
            end

            default: begin
                // Unimplemented opcode: behaves as NOP.
            end
        endcase
    end
endmodule
