`timescale 1ns/1ps

module tb_imem;
    logic [31:0] pc;
    logic [31:0] instr;

    imem #(.WORDS(1024), .INIT("build/firmware.hex")) uut (
        .pc(pc),
        .instr(instr)
    );

    initial begin
        pc = 32'd0;  #10 $display("pc:%0d instr:%h", pc, instr);
        pc = 32'd4;  #10 $display("pc:%0d instr:%h", pc, instr);
        pc = 32'd8;  #10 $display("pc:%0d instr:%h", pc, instr);
        pc = 32'd12; #10 $display("pc:%0d instr:%h", pc, instr);
        $finish;
    end
endmodule
