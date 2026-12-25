`timescale 1ns/1ps

// UART receiver: 8 data bits, LSB first, one stop bit.
// parity_mode: 0 = none, 1 = even, 2 = odd. Outputs pulse for one clk.
module uart_rx #(
    parameter integer CLKS_PER_BIT = 16
) (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       rx_serial,
    input  wire [1:0] parity_mode,
    output reg  [7:0] rx_data,
    output reg        rx_valid,
    output reg        parity_error,
    output reg        framing_error
);
    localparam [2:0] RX_IDLE   = 3'd0,
                     RX_START  = 3'd1,
                     RX_DATA   = 3'd2,
                     RX_PARITY = 3'd3,
                     RX_STOP   = 3'd4;

    reg [2:0] state;
    reg [1:0] parity_latch;
    reg [7:0] data_shift;
    reg       parity_accum;
    integer   clk_count;
    integer   bit_index;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state         <= RX_IDLE;
            parity_latch  <= 2'd0;
            data_shift    <= 8'h00;
            rx_data       <= 8'h00;
            rx_valid      <= 1'b0;
            parity_error  <= 1'b0;
            framing_error <= 1'b0;
            parity_accum  <= 1'b0;
            clk_count     <= 0;
            bit_index     <= 0;
        end else begin
            rx_valid      <= 1'b0;
            parity_error  <= 1'b0;
            framing_error <= 1'b0;
            case (state)
                RX_IDLE: begin
                    clk_count <= 0;
                    if (!rx_serial) begin
                        parity_latch <= parity_mode;
                        state        <= RX_START;
                        clk_count    <= 0;
                    end
                end
                RX_START: begin
                    // Confirm the start bit near its center to reject short glitches.
                    if (clk_count == (CLKS_PER_BIT/2)-1) begin
                        clk_count <= 0;
                        if (!rx_serial) begin
                            state       <= RX_DATA;
                            bit_index   <= 0;
                            parity_accum<= 1'b0;
                        end else state <= RX_IDLE;
                    end else clk_count <= clk_count + 1;
                end
                RX_DATA: begin
                    if (clk_count == CLKS_PER_BIT-1) begin
                        clk_count <= 0;
                        data_shift[bit_index] <= rx_serial;
                        parity_accum <= parity_accum ^ rx_serial;
                        if (bit_index == 7) begin
                            if (parity_latch != 2'd0) state <= RX_PARITY;
                            else state <= RX_STOP;
                        end else bit_index <= bit_index + 1;
                    end else clk_count <= clk_count + 1;
                end
                RX_PARITY: begin
                    if (clk_count == CLKS_PER_BIT-1) begin
                        clk_count <= 0;
                        // For even parity, data XOR parity must be 0. For odd it must be 1.
                        parity_error <= (parity_latch == 2'd1) ? (parity_accum ^ rx_serial)
                                                              : ~(parity_accum ^ rx_serial);
                        state <= RX_STOP;
                    end else clk_count <= clk_count + 1;
                end
                RX_STOP: begin
                    if (clk_count == CLKS_PER_BIT-1) begin
                        clk_count <= 0;
                        if (rx_serial) begin
                            rx_data  <= data_shift;
                            rx_valid <= 1'b1;
                        end else framing_error <= 1'b1;
                        state <= RX_IDLE;
                    end else clk_count <= clk_count + 1;
                end
                default: begin
                    state <= RX_IDLE;
                    clk_count <= 0;
                end
            endcase
        end
    end

    initial begin
        if (CLKS_PER_BIT < 2) $error("CLKS_PER_BIT must be at least 2");
    end
endmodule
