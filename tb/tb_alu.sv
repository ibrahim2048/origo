`timescale 1ns/1ps

module tb_alu();

    logic [31:0] a;
    logic [31:0] b;
    logic [3:0] alu_ctrl;

    logic [31:0] result;
    logic zero;

    alu uut (
        .a(a),
        .b(b),
        .alu_ctrl(alu_ctrl),
        .result(result),
        .zero(zero)
    );
    
    initial begin
        a=32'd15; b=32'd10; alu_ctrl = 4'b0000;
        #10;
        $display("ADD: %0d + %0d = %0d | zero %b",a,b,result,zero);

        a=32'd15; b=32'd15; alu_ctrl = 4'b1000;
        #10;
        $display("SUB: %0d - %0d = %0d | zero %b",a,b,result,zero);

        a=32'd3; b=32'd2; alu_ctrl = 4'b0001;
        #10;
        $display("SLL: %0d << %0d = %0d ",a,b,result,zero);

        a=-32'd8; b=32'd1; alu_ctrl = 4'b1101;
        #10;
        $display("SRA: %0d >>> %0d = %0d",$signed(a),b,$signed(result));

        a=-32'd1; b=32'd5; alu_ctrl = 4'b0010;
        #10;
        $display("SLT: %0d < %0d ? result:%0d",$signed(a),b,result);

        a=-32'd1; b=32'd5; alu_ctrl = 4'b0011;
        #10;
        $display("SLTU: %0u < %0u ? result: %0d",a,b,result);

        $finish;
    end

endmodule
