`timescale 1ns/1ps

module tb_uart;
    localparam integer CLKS_PER_BIT = 16;
    localparam integer CLK_PERIOD_NS = 10;
    localparam [1:0] PARITY_NONE = 2'd0, PARITY_EVEN = 2'd1, PARITY_ODD = 2'd2;

    reg clk = 1'b0;
    always #(CLK_PERIOD_NS/2) clk = ~clk;

    reg rst_n = 1'b0;
    reg tx_start = 1'b0;
    reg [7:0] tx_data = 8'h00;
    reg [1:0] parity_mode = PARITY_NONE;
    wire tx_serial, tx_busy;
    wire [7:0] rx_data;
    wire rx_valid, parity_error, framing_error;
    reg line_override_en = 1'b0;
    reg line_override = 1'b1;
    wire serial_line = line_override_en ? line_override : tx_serial;

    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) dut_tx (
        .clk(clk), .rst_n(rst_n), .tx_start(tx_start), .tx_data(tx_data),
        .parity_mode(parity_mode), .tx_serial(tx_serial), .tx_busy(tx_busy)
    );
    uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) dut_rx (
        .clk(clk), .rst_n(rst_n), .rx_serial(serial_line), .parity_mode(parity_mode),
        .rx_data(rx_data), .rx_valid(rx_valid), .parity_error(parity_error),
        .framing_error(framing_error)
    );

    integer passed = 0;
    integer failed = 0;
    integer valid_count = 0;
    integer parity_error_count = 0;
    integer framing_error_count = 0;
    integer valid_before_bad_stop = 0;
    reg expected_error_mode;
    reg [7:0] expected;

    always @(posedge clk) begin
        if (rx_valid) valid_count <= valid_count + 1;
        if (parity_error) parity_error_count <= parity_error_count + 1;
        if (framing_error) framing_error_count <= framing_error_count + 1;
    end

    task automatic check(input reg condition, input [8*96-1:0] message);
        begin
            if (condition) begin
                passed = passed + 1;
                $display("PASS: %0s", message);
            end else begin
                failed = failed + 1;
                $display("FAIL: %0s", message);
            end
        end
    endtask

    task automatic send_byte(input [7:0] value, input [1:0] mode);
        integer timeout;
        begin
            @(negedge clk);
            tx_data = value;
            parity_mode = mode;
            tx_start = 1'b1;
            @(negedge clk);
            tx_start = 1'b0;
            timeout = 0;
            while (tx_busy && timeout < 300) begin
                @(negedge clk);
                timeout = timeout + 1;
            end
            // allow receiver's final sample and registered output pulse to settle
            repeat (2) @(negedge clk);
            expected = value;
            check(rx_valid === 1'b0, "rx_valid is a one-cycle pulse");
            check(rx_data === value, "received byte matches transmitted byte");
            check(timeout < 300, "transmitter returned to idle");
        end
    endtask

    task automatic wait_for_counts(input integer target_valid, input integer target_parity, input integer target_frame);
        integer timeout;
        begin
            timeout = 0;
            while ((valid_count < target_valid || parity_error_count < target_parity || framing_error_count < target_frame) && timeout < 400) begin
                @(negedge clk);
                timeout = timeout + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("build/uart.vcd");
        $dumpvars(0, tb_uart);
        repeat (4) @(negedge clk);
        rst_n = 1'b1;
        repeat (2) @(negedge clk);

        send_byte(8'hA5, PARITY_NONE);
        send_byte(8'h00, PARITY_NONE);
        send_byte(8'hFF, PARITY_NONE);
        send_byte(8'h3C, PARITY_EVEN);
        check(parity_error_count == 0, "even parity accepted");
        send_byte(8'h96, PARITY_ODD);
        check(parity_error_count == 0, "odd parity accepted");

        // Inject an intentionally incorrect parity bit on a valid frame.
        @(negedge clk);
        expected_error_mode = 1'b1;
        parity_mode = PARITY_EVEN;
        line_override_en = 1'b1;
        line_override = 1'b1;
        repeat (3) @(negedge clk);
        line_override = 1'b0; // start bit
        repeat (CLKS_PER_BIT) @(negedge clk);
        for (integer i = 0; i < 8; i = i + 1) begin
            line_override = (8'h55 >> i) & 1'b1;
            repeat (CLKS_PER_BIT) @(negedge clk);
        end
        line_override = 1'b1; // 0x55 has four ones, so even parity should be 0; inject wrong 1
        repeat (CLKS_PER_BIT) @(negedge clk);
        line_override = 1'b1; // stop
        repeat (CLKS_PER_BIT) @(negedge clk);
        line_override_en = 1'b0;
        wait_for_counts(5, 1, 0);
        check(parity_error_count == 1, "incorrect parity is reported");

        // Inject a low stop bit; receiver must report framing error and not assert valid.
        valid_before_bad_stop = valid_count;
        @(negedge clk);
        line_override_en = 1'b1;
        line_override = 1'b0;
        repeat (CLKS_PER_BIT) @(negedge clk);
        for (integer j = 0; j < 8; j = j + 1) begin
            line_override = (8'hC3 >> j) & 1'b1;
            repeat (CLKS_PER_BIT) @(negedge clk);
        end
        line_override = 1'b0; // correct even parity for 0xC3 (four ones)
        repeat (CLKS_PER_BIT) @(negedge clk);
        line_override = 1'b0; // invalid stop bit
        repeat (CLKS_PER_BIT) @(negedge clk);
        line_override = 1'b1;
        line_override_en = 1'b0;
        wait_for_counts(5, 1, 1);
        check(framing_error_count == 1, "low stop bit is reported as framing error");
        check(valid_count == valid_before_bad_stop, "bad stop bit does not produce rx_valid");

        $display("\nRESULT: %0d passed, %0d failed", passed, failed);
        if (failed != 0) $fatal(1, "UART testbench failed");
        $finish;
    end

    initial begin
        #200000;
        $fatal(1, "Simulation timed out");
    end
endmodule
