`timescale 1ns / 1ps

// AXI4-Lite slave subsystem:
//   0x0000_0000 - RAM (byte addressable, word-addressed ram32)
//   0x1000_0000 - GPIO LEDs
//   0x1000_0004 - UART TX data (write) / ready (read bit 0)
//   0x1000_0008 - UART RX data (read clears rx_valid)
//   0x1000_000C - status: [2] timer_irq, [1] tx_ready, [0] rx_valid
//   0x1000_0010 - timer counter
module axi_subsys #(
    parameter int RAM_WORDS   = 3072,
    parameter     FW_HEX      = "firmware.hex",
    parameter int UART_DIV    = 234,
    parameter int TIMER_LIMIT = 27000000
) (
    input  logic       clk,
    input  logic       reset,

    output logic [7:0] leds,
    output logic       uart_tx_pin,
    input  logic       uart_rx_pin,
    output logic       timer_irq,

    axi4_lite_if.slave s_axi
);
    localparam int AW = $clog2(RAM_WORDS);
    localparam logic [31:0] RAM_BYTES = RAM_WORDS * 4;

    // ------------------------------------------------------------- Decoding
    function automatic logic is_ram(input logic [31:0] a);
        is_ram = (a[31:16] == 16'h0000) && ({16'b0, a[15:0]} < RAM_BYTES);
    endfunction

    function automatic logic is_mmio(input logic [19:0] a_hi);
        is_mmio = (a_hi == 20'h10000);
    endfunction

    // ------------------------------------------------------------- AXI FSM
    localparam logic [1:0] S_IDLE    = 2'd0;
    localparam logic [1:0] S_READ    = 2'd1;
    localparam logic [1:0] S_WR_RESP = 2'd2;
    logic [1:0] state;

    logic        aw_hold, w_hold;
    logic [31:0] awaddr_q, wdata_q;
    logic [3:0]  wstrb_q;
    logic [31:0] araddr_q;

    logic aw_hs, w_hs, ar_hs;
    logic have_aw, have_w, wr_commit;

    logic [31:0] eff_awaddr, eff_wdata;
    logic [3:0]  eff_wstrb;

    logic        ram_write, ram_read_start, ram_en;
    logic [AW-1:0] ram_addr;
    logic [31:0] ram_wdata, ram_rdata;
    logic [3:0]  ram_wstrb;

    logic        mmio_write, gpio_we, uart_we, rx_clear;
    logic        rx_valid_pulse, rx_valid;
    logic [7:0]  rx_data, rx_byte;
    logic        uart_tx_ready;
    logic [31:0] timer_count;
    logic [31:0] mmio_rdata;

    assign s_axi.awready = (state == S_IDLE) && !aw_hold;
    assign s_axi.wready  = (state == S_IDLE) && !w_hold;
    assign s_axi.arready = (state == S_IDLE) && !aw_hold && !w_hold &&
                           !s_axi.awvalid && !s_axi.wvalid;

    assign aw_hs = s_axi.awvalid && s_axi.awready;
    assign w_hs  = s_axi.wvalid  && s_axi.wready;
    assign ar_hs = s_axi.arvalid && s_axi.arready;

    assign have_aw = aw_hold || aw_hs;
    assign have_w  = w_hold || w_hs;
    assign wr_commit = (state == S_IDLE) && have_aw && have_w;

    assign eff_awaddr = aw_hold ? awaddr_q : s_axi.awaddr;
    assign eff_wdata  = w_hold  ? wdata_q  : s_axi.wdata;
    assign eff_wstrb  = w_hold  ? wstrb_q  : s_axi.wstrb;

    assign ram_write      = wr_commit && is_ram(eff_awaddr) && (|eff_wstrb);
    assign ram_read_start = ar_hs && is_ram(s_axi.araddr);
    assign ram_en         = ram_write || ram_read_start;
    assign ram_addr       = ram_write ? eff_awaddr[AW+1:2] : s_axi.araddr[AW+1:2];
    assign ram_wdata      = eff_wdata;
    assign ram_wstrb      = ram_write ? eff_wstrb : 4'b0000;

    assign mmio_write = wr_commit && is_mmio(eff_awaddr[31:12]);
    assign gpio_we    = mmio_write && (eff_awaddr[11:0] == 12'h000) && eff_wstrb[0];
    assign uart_we    = mmio_write && (eff_awaddr[11:0] == 12'h004) && eff_wstrb[0];
    assign rx_clear   = ar_hs && is_mmio(s_axi.araddr[31:12]) && (s_axi.araddr[11:0] == 12'h008);

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            state    <= S_IDLE;
            aw_hold  <= 1'b0;
            w_hold   <= 1'b0;
            awaddr_q <= 32'b0;
            wdata_q  <= 32'b0;
            wstrb_q  <= 4'b0;
            araddr_q <= 32'b0;
        end else begin
            case (state)
                S_IDLE: begin
                    if (aw_hs) begin
                        awaddr_q <= s_axi.awaddr;
                        aw_hold  <= 1'b1;
                    end
                    if (w_hs) begin
                        wdata_q <= s_axi.wdata;
                        wstrb_q <= s_axi.wstrb;
                        w_hold  <= 1'b1;
                    end
                    if (wr_commit) begin
                        aw_hold <= 1'b0;
                        w_hold  <= 1'b0;
                        state   <= S_WR_RESP;
                    end else if (ar_hs) begin
                        araddr_q <= s_axi.araddr;
                        state    <= S_READ;
                    end
                end

                S_READ: begin
                    if (s_axi.rready) state <= S_IDLE;
                end

                S_WR_RESP: begin
                    if (s_axi.bready) state <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end

    // ------------------------------------------------------------- RAM
    ram32 #(
        .WORDS(RAM_WORDS),
        .INIT(FW_HEX)
    ) u_ram (
        .clk(clk),
        .en(ram_en),
        .wstrb(ram_wstrb),
        .addr(ram_addr),
        .wdata(ram_wdata),
        .rdata(ram_rdata)
    );

    // ---------------------------------------------------------- Peripherals
    gpio u_gpio (
        .clk(clk),
        .reset(reset),
        .we(gpio_we),
        .write_data(eff_wdata[7:0]),
        .leds(leds)
    );

    uart_tx #(
        .CLOCKS_PER_BIT(UART_DIV)
    ) u_uart_tx (
        .clk(clk),
        .reset(reset),
        .we(uart_we),
        .data_in(eff_wdata[7:0]),
        .tx(uart_tx_pin),
        .ready(uart_tx_ready)
    );

    uart_rx #(
        .CLOCKS_PER_BIT(UART_DIV)
    ) u_uart_rx (
        .clk(clk),
        .rst(reset),
        .rx(uart_rx_pin),
        .data(rx_data),
        .valid(rx_valid_pulse)
    );

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            rx_byte  <= 8'd0;
            rx_valid <= 1'b0;
        end else begin
            if (rx_valid_pulse) begin
                rx_byte  <= rx_data;
                rx_valid <= 1'b1;
            end else if (rx_clear) begin
                rx_valid <= 1'b0;
            end
        end
    end

    timer #(
        .LIMIT(TIMER_LIMIT)
    ) u_timer (
        .clk(clk),
        .reset(reset),
        .irq(timer_irq),
        .count(timer_count)
    );

    // ------------------------------------------------------- Read response
    always_comb begin
        case (araddr_q[11:0])
            12'h000: mmio_rdata = {24'b0, leds};
            12'h004: mmio_rdata = {31'b0, uart_tx_ready};
            12'h008: mmio_rdata = {24'b0, rx_byte};
            12'h00C: mmio_rdata = {29'b0, timer_irq, uart_tx_ready, rx_valid};
            12'h010: mmio_rdata = timer_count;
            default: mmio_rdata = 32'b0;
        endcase
    end

    assign s_axi.rvalid = (state == S_READ);
    assign s_axi.rdata  = is_ram(araddr_q)  ? ram_rdata :
                          is_mmio(araddr_q[31:12]) ? mmio_rdata : 32'b0;
    assign s_axi.rresp  = 2'b00;

    assign s_axi.bvalid = (state == S_WR_RESP);
    assign s_axi.bresp  = 2'b00;
endmodule
