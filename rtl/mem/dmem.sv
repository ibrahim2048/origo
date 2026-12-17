`timescale 1ns / 1ps

module dmem (
    input  logic        clk,
    input  logic        we,          
    input  logic [31:0] address,     
    input  logic [31:0] write_data,
      
    output logic [31:0] read_data    
);

    logic [31:0] ram [0:63];

    assign read_data = ram[address[31:2]];

    always_ff @(posedge clk) begin
        if (we) begin
            ram[address[31:2]] <= write_data;
        end
    end

endmodule