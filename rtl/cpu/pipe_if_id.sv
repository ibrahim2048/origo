`timescale 1ns / 1ps

module pipe_if_id (
    input  logic        clk,
    input  logic        reset,
    input  logic        stall,       
    input  logic        flush_if_id, 
    
    input  logic [31:0] if_pc,
    input  logic [31:0] if_instr,
    
    output logic [31:0] id_pc,
    output logic [31:0] id_instr
);

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin // SADECE Donanımsal Asenkron Reset
            id_pc          <= 32'b0;
            id_instr <= 32'h00000013; // NOP
        end else if (flush_if_id) begin // Senkron Temizleme (Sifon)
            id_pc          <= 32'b0;
            id_instr <= 32'h00000013; // NOP
        end else if (!stall) begin      // Fren yoksa veriyi aktar
            id_pc          <= if_pc;
            id_instr <= if_instr;
        end
    end
endmodule