`timescale 1ns/1ps

// Synchronous first-in, first-out queue with explicit overflow/underflow pulses.
// Simultaneous read/write is supported while the FIFO is non-empty. When full,
// simultaneous read/write retires the old head and accepts the new word.
// When empty, simultaneous read/write accepts the write and reports underflow
// for the read (there is no empty bypass path).
module sync_fifo #(
    parameter integer DATA_WIDTH = 8,
    parameter integer DEPTH = 4,
    parameter integer PTR_WIDTH = (DEPTH <= 2) ? 1 : $clog2(DEPTH),
    parameter integer COUNT_WIDTH = $clog2(DEPTH + 1)
) (
    input  logic                   clk,
    input  logic                   rst_n,
    input  logic                   wr_en,
    input  logic [DATA_WIDTH-1:0]  wr_data,
    input  logic                   rd_en,
    output logic [DATA_WIDTH-1:0]  rd_data,
    output logic                   full,
    output logic                   empty,
    output logic [COUNT_WIDTH-1:0] count,
    output logic                   overflow,
    output logic                   underflow
);
    logic [DATA_WIDTH-1:0] mem [0:DEPTH-1];
    logic [PTR_WIDTH-1:0] wr_ptr;
    logic [PTR_WIDTH-1:0] rd_ptr;
    logic wr_accept;
    logic rd_accept;

    always_comb begin
        empty = (count == 0);
        full = (count == DEPTH);
        rd_accept = rd_en && !empty;
        // Permit replacement in a full FIFO when a valid read happens too.
        wr_accept = wr_en && (!full || rd_accept);
    end

    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr    <= '0;
            rd_ptr    <= '0;
            count     <= '0;
            rd_data   <= '0;
            overflow  <= 1'b0;
            underflow <= 1'b0;
        end else begin
            overflow  <= wr_en && !wr_accept;
            underflow <= rd_en && !rd_accept;

            if (wr_accept) begin
                mem[wr_ptr] <= wr_data;
                if (wr_ptr == DEPTH-1) wr_ptr <= '0;
                else                   wr_ptr <= wr_ptr + 1'b1;
            end

            if (rd_accept) begin
                rd_data <= mem[rd_ptr];
                if (rd_ptr == DEPTH-1) rd_ptr <= '0;
                else                   rd_ptr <= rd_ptr + 1'b1;
            end

            case ({wr_accept, rd_accept})
                2'b10: count <= count + 1'b1;
                2'b01: count <= count - 1'b1;
                default: count <= count;
            endcase
        end
    end

    initial begin
        if (DATA_WIDTH < 1) $error("DATA_WIDTH must be at least 1");
        if (DEPTH < 2) $error("DEPTH must be at least 2");
        if ((1 << PTR_WIDTH) < DEPTH) $error("PTR_WIDTH cannot address DEPTH entries");
        if ((1 << COUNT_WIDTH) <= DEPTH) $error("COUNT_WIDTH cannot represent DEPTH");
    end
endmodule
