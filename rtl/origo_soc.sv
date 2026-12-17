`timescale 1ns / 1ps

module soc #(
    parameter int CLK_HZ = 27000000,
    parameter int UART_DIV = 234,
    parameter int RAM_WORDS = 3072,
    parameter FW_HEX = "firmware.hex"
) (
    input logic clk, input logic reset,
    output logic [7:0] leds, output logic uart_tx_pin, input logic uart_rx_pin,
    output logic tft_cs, output logic tft_dc, output logic tft_res, output logic tft_mosi, output logic tft_sck
);