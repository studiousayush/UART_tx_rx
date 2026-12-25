`timescale 1ns/1ps

// UART transmitter: 8 data bits, LSB first, one stop bit.
// parity_mode: 0 = none, 1 = even, 2 = odd.
module uart_tx #(
    parameter integer CLKS_PER_BIT = 16
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       tx_start,
    input  wire [7:0] tx_data,
    input  wire [1:0] parity_mode,
    output reg        tx_serial,
    output reg        tx_busy
);
    localparam [2:0] TX_IDLE   = 3'd0,
                     TX_START  = 3'd1,
                     TX_DATA   = 3'd2,
                     TX_PARITY = 3'd3,
                     TX_STOP   = 3'd4;

    reg [2:0] state;
    reg [7:0] data_latch;
    reg [1:0] parity_latch;
    reg       parity_bit;
    integer   clk_count;
    integer   bit_index;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state       <= TX_IDLE;
            tx_serial   <= 1'b1;
            tx_busy     <= 1'b0;
            data_latch  <= 8'h00;
            parity_latch<= 2'd0;
            parity_bit  <= 1'b0;
            clk_count   <= 0;
            bit_index   <= 0;
        end else begin
            case (state)
                TX_IDLE: begin
                    tx_serial <= 1'b1;
                    tx_busy   <= 1'b0;
                    clk_count <= 0;
                    if (tx_start) begin
                        data_latch   <= tx_data;
                        parity_latch <= parity_mode;
                        // XOR is 1 for odd population count; even parity sends it unchanged.
                        parity_bit   <= (parity_mode == 2'd2) ? ~(^tx_data) : (^tx_data);
                        tx_serial    <= 1'b0;
                        tx_busy      <= 1'b1;
                        state        <= TX_START;
                        clk_count    <= 0;
                    end
                end
                TX_START: begin
                    if (clk_count == CLKS_PER_BIT-1) begin
                        clk_count <= 0;
                        bit_index <= 0;
                        tx_serial <= data_latch[0];
                        state     <= TX_DATA;
                    end else clk_count <= clk_count + 1;
                end
                TX_DATA: begin
                    if (clk_count == CLKS_PER_BIT-1) begin
                        clk_count <= 0;
                        if (bit_index == 7) begin
                            if (parity_latch != 2'd0) begin
                                tx_serial <= parity_bit;
                                state     <= TX_PARITY;
                            end else begin
                                tx_serial <= 1'b1;
                                state     <= TX_STOP;
                            end
                        end else begin
                            bit_index <= bit_index + 1;
                            tx_serial <= data_latch[bit_index + 1];
                        end
                    end else clk_count <= clk_count + 1;
                end
                TX_PARITY: begin
                    if (clk_count == CLKS_PER_BIT-1) begin
                        clk_count <= 0;
                        tx_serial <= 1'b1;
                        state     <= TX_STOP;
                    end else clk_count <= clk_count + 1;
                end
                TX_STOP: begin
                    if (clk_count == CLKS_PER_BIT-1) begin
                        clk_count <= 0;
                        tx_serial <= 1'b1;
                        tx_busy   <= 1'b0;
                        state     <= TX_IDLE;
                    end else clk_count <= clk_count + 1;
                end
                default: begin
                    state     <= TX_IDLE;
                    tx_serial <= 1'b1;
                    tx_busy   <= 1'b0;
                end
            endcase
        end
    end

    initial begin
        if (CLKS_PER_BIT < 2) $error("CLKS_PER_BIT must be at least 2");
    end
endmodule
