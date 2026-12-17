`timescale 1ns / 1ps

// Simulasyon icin Gowin rPLL yerine gecen basit model: CLKOUT = sabit 108 MHz
// (27 MHz x 4). Sadece soc.sv'deki kullanim kadar port/parametre tasir.
module rPLL #(
    parameter FCLKIN = "100.0",
    parameter DYN_IDIV_SEL = "false",
    parameter IDIV_SEL = 0,
    parameter DYN_FBDIV_SEL = "false",
    parameter FBDIV_SEL = 0,
    parameter DYN_ODIV_SEL = "false",
    parameter ODIV_SEL = 8,
    parameter PSDA_SEL = "0000",
    parameter DYN_DA_EN = "false",
    parameter DUTYDA_SEL = "1000",
    parameter CLKOUT_FT_DIR = 1'b1,
    parameter CLKOUTP_FT_DIR = 1'b1,
    parameter CLKOUT_DLY_STEP = 0,
    parameter CLKOUTP_DLY_STEP = 0,
    parameter CLKFB_SEL = "internal",
    parameter CLKOUT_BYPASS = "false",
    parameter CLKOUTP_BYPASS = "false",
    parameter CLKOUTD_BYPASS = "false",
    parameter DYN_SDIV_SEL = 2,
    parameter CLKOUTD_SRC = "CLKOUT",
    parameter CLKOUTD3_SRC = "CLKOUT",
    parameter DEVICE = "GW1N-1"
) (
    output logic CLKOUT,
    output logic LOCK,
    output logic CLKOUTP,
    output logic CLKOUTD,
    output logic CLKOUTD3,
    input  logic RESET,
    input  logic RESET_P,
    input  logic CLKIN,
    input  logic CLKFB,
    input  logic [5:0] FBDSEL,
    input  logic [5:0] IDSEL,
    input  logic [5:0] ODSEL,
    input  logic [3:0] PSDA,
    input  logic [3:0] DUTYDA,
    input  logic [3:0] FDLY
);
    initial begin
        CLKOUT = 1'b0; LOCK = 1'b0; CLKOUTP = 1'b0; CLKOUTD = 1'b0; CLKOUTD3 = 1'b0;
        #2000 LOCK = 1'b1;
    end
    always #4.6296 CLKOUT = ~CLKOUT;   // 108 MHz
endmodule
