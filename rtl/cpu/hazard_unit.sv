`timescale 1ns / 1ps

// Detects load-use hazards and taken control transfers in the EX stage.
module hazard_unit (
    input  logic [4:0] id_rs1_addr,
    input  logic [4:0] id_rs2_addr,
    input  logic       ex_mem_to_reg,
    input  logic [4:0] ex_rd_addr,
    input  logic       ex_take_branch,

    output logic       stall,
    output logic       flush_if_id,
    output logic       flush_id_ex
);
    logic load_use;

    always_comb begin
        load_use = ex_mem_to_reg && (ex_rd_addr != 5'd0) &&
                   ((ex_rd_addr == id_rs1_addr) || (ex_rd_addr == id_rs2_addr));

        stall       = load_use;
        flush_if_id = ex_take_branch;
        flush_id_ex = load_use | ex_take_branch;
    end
endmodule
