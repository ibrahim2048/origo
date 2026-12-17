`timescale 1ns / 1ps

module csr (
    input logic clk,
    input logic reset,

    input logic ext_irq,  //interrupt request

    input logic [31:0] current_pc,
    input logic [31:0] instr,

    output logic trap_taken,
    output logic [31:0] trap_addr,
    output logic [31:0] return_pc
);

    logic [31:0] mepc; //machine expection program counter
    logic [31:0] mtvec; //machine trap vector base adress
    logic mie; //master interrupt enable

    assign trap_taken = mie & ext_irq;

    assign trap_addr = mtvec;
    assign return_pc = mepc;

    logic is_mret; //machine return
    assign is_mret = (instr == 32'h32000073);

    always_ff @(posedge clk or posedge reset) begin
        
        if(reset) begin
            mie <= 1'b1;
            mepc <= 32'b0;
            mtvec <= 32'h00000010;
        end

        else begin
            if(trap_taken) begin
                mepc <= current_pc;
                mie <= 1'b0;
            end

            else if(is_mret) begin
                mie <= 1'b1;
            end

        end
    end
endmodule
        
            


