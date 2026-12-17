`timescale 1ns/1ps

module regfile(
    input logic clk,
    input logic we, //write enable
    input logic [4:0] rs1, //read source
    input logic [4:0] rs2, 
    input logic [4:0] rd,//read destination
    input logic [31:0] write_data,

    output logic [31:0] read_data1,
    output logic [31:0] read_data2
);

    logic [31:0] registers [31:0];

    assign read_data1 = (rs1==5'd0) ? 32'd0 : registers [rs1];
    assign read_data2 = (rs2==5'd0) ? 32'd0 : registers [rs2];

    always_ff @(posedge clk) begin
        if (we && rd!=5'd0) begin
            registers[rd] <= write_data;
        end
    end
endmodule
