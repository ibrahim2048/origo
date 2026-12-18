`timescale 1ns / 1ps

// Origo SoC top level: RV32I core, instruction ROM, and AXI4-Lite memory/
// peripheral subsystem.
module origo_soc #(
    parameter int CLK_HZ      = 27000000,
    parameter int UART_DIV    = 234,
    parameter int RAM_WORDS   = 3072,
    parameter     FW_HEX      = "firmware.hex",
    parameter int TIMER_LIMIT = CLK_HZ
) (
    input  logic       clk,
    input  logic       reset,

    output logic [7:0] leds,
    output logic       uart_tx_pin,
    input  logic       uart_rx_pin
);
    logic [31:0] imem_addr, imem_instr;
    logic        timer_irq;

    axi4_lite_if #(
        .DATA_WIDTH(32),
        .ADDR_WIDTH(32)
    ) data_bus ();

    origo_core u_core (
        .clk(clk),
        .reset(reset),
        .ext_irq(timer_irq),
        .instr_addr(imem_addr),
        .instr_data(imem_instr),
        .m_axi(data_bus)
    );

    imem #(
        .WORDS(1024),
        .INIT(FW_HEX)
    ) u_imem (
        .pc(imem_addr),
        .instr(imem_instr)
    );

    axi_subsys #(
        .RAM_WORDS(RAM_WORDS),
        .FW_HEX(FW_HEX),
        .UART_DIV(UART_DIV),
        .TIMER_LIMIT(TIMER_LIMIT)
    ) u_subsys (
        .clk(clk),
        .reset(reset),
        .leds(leds),
        .uart_tx_pin(uart_tx_pin),
        .uart_rx_pin(uart_rx_pin),
        .timer_irq(timer_irq),
        .s_axi(data_bus)
    );
endmodule
