`timescale 1ns / 1ps

// UART receiver: 8N1, samples at bit centre. valid is a single-cycle pulse.
module uart_rx #(
    parameter int CLOCKS_PER_BIT = 234
) (
    input  logic       clk,
    input  logic       rst,
    input  logic       rx,
    output logic [7:0] data,
    output logic       valid
);
    typedef enum logic [1:0] {IDLE, START, DATA, STOP} state_t;
    state_t      state;
    logic [1:0]  sync;
    logic        rx_s;
    logic [15:0] cnt;
    logic [2:0]  bit_i;
    logic [7:0]  sh;

    assign rx_s = sync[1];

    always_ff @(posedge clk or posedge rst) begin
        if (rst) sync <= 2'b11;
        else     sync <= {sync[0], rx};
    end

    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
            state <= IDLE;
            cnt   <= 16'd0;
            bit_i <= 3'd0;
            sh    <= 8'd0;
            data  <= 8'd0;
            valid <= 1'b0;
        end else begin
            valid <= 1'b0;
            case (state)
                IDLE: begin
                    cnt <= 16'd0;
                    if (!rx_s) state <= START;
                end
                START: begin
                    if (cnt == 16'(CLOCKS_PER_BIT / 2 - 1)) begin
                        cnt   <= 16'd0;
                        bit_i <= 3'd0;
                        state <= rx_s ? IDLE : DATA;
                    end else begin
                        cnt <= cnt + 16'd1;
                    end
                end
                DATA: begin
                    if (cnt == 16'(CLOCKS_PER_BIT - 1)) begin
                        cnt <= 16'd0;
                        sh  <= {rx_s, sh[7:1]};
                        if (bit_i == 3'd7) state <= STOP;
                        else               bit_i <= bit_i + 3'd1;
                    end else begin
                        cnt <= cnt + 16'd1;
                    end
                end
                STOP: begin
                    if (cnt == 16'(CLOCKS_PER_BIT - 1)) begin
                        cnt   <= 16'd0;
                        state <= IDLE;
                        if (rx_s) begin
                            data  <= sh;
                            valid <= 1'b1;
                        end
                    end else begin
                        cnt <= cnt + 16'd1;
                    end
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
