`timescale 1ns / 1ps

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
    output logic       jalr


);

    always_comb begin
        
        reg_write   = 1'b0;
        alu_ctrl = 4'b0000;
        alu_src     = 1'b0;
        mem_write   = 1'b0;
        mem_to_reg  = 1'b0;
        branch      = 1'b0;
        jump        = 1'b0;
        jalr        = 1'b0;

        case (opcode)
        
            7'b0110011: begin 
                reg_write = 1'b1; alu_ctrl = funct7_5 ? 4'b1000 : 4'b0000;
            end
            7'b0010011: begin
                reg_write = 1'b1; alu_src = 1'b1; alu_ctrl = 4'b0000;
            end
            7'b0000011: begin 
                reg_write = 1'b1; alu_src = 1'b1; mem_to_reg = 1'b1; alu_ctrl = 4'b0000;
            end
            7'b0100011: begin 
                alu_src = 1'b1; mem_write = 1'b1; alu_ctrl = 4'b0000;
            end
            
            7'b1100011: begin 
                branch = 1'b1;         
                alu_ctrl = 4'b1000; 
            end

            7'b1101111: begin // JAL (Fonksiyonu Çağır)
            jump = 1'b1; reg_write = 1'b1; 
            end

            7'b1100111: begin // JALR (Fonksiyondan Geri Dön)
            jalr = 1'b1; reg_write = 1'b1; alu_src = 1'b1; alu_ctrl = 4'b0000;
            end

        
        endcase
    end
endmodule