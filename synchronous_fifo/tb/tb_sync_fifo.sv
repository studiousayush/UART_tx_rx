`timescale 1ns/1ps

module tb_sync_fifo;
    localparam integer DATA_WIDTH = 8;
    localparam integer DEPTH = 4;
    localparam integer COUNT_WIDTH = $clog2(DEPTH + 1);

    logic clk = 1'b0;
    always #5 clk = ~clk;

    logic rst_n = 1'b0;
    logic wr_en = 1'b0;
    logic [DATA_WIDTH-1:0] wr_data = '0;
    logic rd_en = 1'b0;
    wire [DATA_WIDTH-1:0] rd_data;
    wire full, empty, overflow, underflow;
    wire [COUNT_WIDTH-1:0] count;

    sync_fifo #(.DATA_WIDTH(DATA_WIDTH), .DEPTH(DEPTH)) dut (.*);

    integer passed = 0;
    integer failed = 0;

    task automatic check(input logic condition, input string message);
        begin
            if (condition) begin
                passed = passed + 1;
                $display("PASS: %s", message);
            end else begin
                failed = failed + 1;
                $display("FAIL: %s", message);
            end
            assert (condition) else $error("Assertion failed: %s", message);
        end
    endtask

    task automatic idle_cycle;
        begin
            @(negedge clk);
            wr_en = 1'b0;
            rd_en = 1'b0;
            @(posedge clk);
            #1;
        end
    endtask

    task automatic write_word(input logic [DATA_WIDTH-1:0] value);
        begin
            @(negedge clk);
            wr_en = 1'b1;
            wr_data = value;
            rd_en = 1'b0;
            @(posedge clk);
            #1;
            wr_en = 1'b0;
        end
    endtask

    task automatic read_word(input logic [DATA_WIDTH-1:0] expected);
        begin
            @(negedge clk);
            wr_en = 1'b0;
            rd_en = 1'b1;
            @(posedge clk);
            #1;
            check(rd_data === expected, $sformatf("read data is 0x%02h", expected));
            rd_en = 1'b0;
        end
    endtask

    initial begin
        $dumpfile("build/sync_fifo.vcd");
        $dumpvars(0, tb_sync_fifo);

        repeat (2) @(negedge clk);
        rst_n = 1'b1;
        idle_cycle();
        check(empty && !full && count == 0, "reset starts empty");

        // Empty read: flag the request without changing occupancy.
        @(negedge clk);
        rd_en = 1'b1;
        @(posedge clk);
        #1;
        check(underflow && empty && count == 0, "read while empty raises underflow");
        rd_en = 1'b0;
        idle_cycle();
        check(!underflow, "underflow is a one-cycle pulse");

        write_word(8'h10);
        write_word(8'h20);
        write_word(8'h30);
        write_word(8'h40);
        check(full && !empty && count == DEPTH, "four writes fill the FIFO");

        // Full write without read is rejected; stored data stays intact.
        write_word(8'hEE);
        check(overflow && full && count == DEPTH, "write while full raises overflow");
        idle_cycle();
        check(!overflow, "overflow is a one-cycle pulse");

        // At full, a simultaneous read/write replaces the old head in order.
        @(negedge clk);
        wr_en = 1'b1;
        wr_data = 8'h55;
        rd_en = 1'b1;
        @(posedge clk);
        #1;
        check(rd_data == 8'h10, "full simultaneous operation returns old head");
        check(full && count == DEPTH && !overflow && !underflow,
              "full simultaneous operation keeps occupancy and has no error");
        wr_en = 1'b0;
        rd_en = 1'b0;

        read_word(8'h20);
        read_word(8'h30);
        read_word(8'h40);
        read_word(8'h55);
        check(empty && count == 0, "FIFO drains in first-in, first-out order");

        // Empty simultaneous request accepts the write but cannot return it
        // on the same cycle; the read request is reported as underflow.
        @(negedge clk);
        wr_en = 1'b1;
        wr_data = 8'hA6;
        rd_en = 1'b1;
        @(posedge clk);
        #1;
        check(underflow && count == 1 && !empty,
              "empty simultaneous request writes and flags the read");
        wr_en = 1'b0;
        rd_en = 1'b0;
        read_word(8'hA6);
        check(empty && !full, "single-word enqueue and dequeue completes cleanly");

        // Extra fill/drain cycles force pointer wraparound several times.
        write_word(8'hC1);
        write_word(8'hC2);
        read_word(8'hC1);
        write_word(8'hC3);
        write_word(8'hC4);
        read_word(8'hC2);
        read_word(8'hC3);
        read_word(8'hC4);
        check(empty && count == 0, "wrapped pointers preserve ordering");

        $display("\nRESULT: %0d passed, %0d failed", passed, failed);
        if (failed != 0) $fatal(1, "FIFO testbench failed");
        $finish;
    end

    initial begin
        #10000;
        $fatal(1, "Simulation timed out");
    end
endmodule
