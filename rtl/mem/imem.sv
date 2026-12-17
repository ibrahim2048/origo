`timescale 1ns / 1ps

module imem (
    input  logic [31:0] pc,
    output logic [31:0] instr
);
   
    logic [31:0] rom [0:1023];

    initial begin
        $readmemh("firmware.hex", rom);
    end
    
    assign instr = rom[pc[31:2]];

endmodule