`timescale 1ns/1ps

module tb_regfile;
    logic        clk = 1'b0;
    logic        we;
    logic [4:0]  rs1, rs2, rd;
    logic [31:0] write_data;
    logic [31:0] read_data1, read_data2;

    regfile uut (
        .clk(clk),
        .we(we),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .write_data(write_data),
        .read_data1(read_data1),
        .read_data2(read_data2)
    );

    always #5 clk <= ~clk;

    initial begin
        we = 0; rs1 = 0; rs2 = 0; rd = 0; write_data = 0;
        #10;
        we = 1; rd = 5'd5; write_data = 32'd100;
        #10;
        we = 0;

        rs1 = 5'd5;
        #1;
        $display("value:%0d (expected 100)", read_data1);

        #10;
        we = 1; rd = 5'd0; write_data = 32'd999;
        #10;
        we = 0;

        rs2 = 5'd0;
        #1;
        $display("value:%0d (expected 0)", read_data2);
        $finish;
    end
endmodule
