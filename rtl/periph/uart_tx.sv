`timescale 1ns / 1ps

// UART transmitter: 8N1, LSB first.
module uart_tx #(
    parameter int CLOCKS_PER_BIT = 234
) (
    input  logic       clk,
    input  logic       reset,
    input  logic       we,
    input  logic [7:0] data_in,
    output logic       tx,
    output logic       ready
);
    typedef enum logic [1:0] {IDLE, START, DATA, STOP} state_t;
    state_t state;

    logic [7:0]  tx_data;
    logic [2:0]  bit_index;
    logic [15:0] clock_count;

    always_ff @(posedge clk or posedge reset) begin
        if (reset) begin
            state       <= IDLE;
            tx          <= 1'b1;
            ready       <= 1'b1;
            clock_count <= 16'd0;
            bit_index   <= 3'd0;
            tx_data     <= 8'd0;
        end else begin
            case (state)
                IDLE: begin
                    tx    <= 1'b1;
                    ready <= 1'b1;
                    if (we) begin
                        tx_data <= data_in;
                        state   <= START;
                        ready   <= 1'b0;
                    end
                end

                START: begin
                    tx <= 1'b0;
                    if (clock_count < 16'(CLOCKS_PER_BIT - 1)) begin
                        clock_count <= clock_count + 16'd1;
                    end else begin
                        clock_count <= 16'd0;
                        state <= DATA;
                    end
                end

                DATA: begin
                    tx <= tx_data[bit_index];
                    if (clock_count < 16'(CLOCKS_PER_BIT - 1)) begin
                        clock_count <= clock_count + 16'd1;
                    end else begin
                        clock_count <= 16'd0;
                        if (bit_index < 3'd7) begin
                            bit_index <= bit_index + 3'd1;
                        end else begin
                            bit_index <= 3'd0;
                            state <= STOP;
                        end
                    end
                end

                STOP: begin
                    tx <= 1'b1;
                    if (clock_count < 16'(CLOCKS_PER_BIT - 1)) begin
                        clock_count <= clock_count + 16'd1;
                    end else begin
                        clock_count <= 16'd0;
                        state <= IDLE;
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end
endmodule
