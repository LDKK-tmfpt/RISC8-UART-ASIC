`timescale 1ns/1ps

module tb_risc8_uart;

    // ---------------- parameters ----------------
`ifdef GATE_LEVEL
    localparam CPB = 1736;
`else
    localparam CPB = 16;
`endif
    localparam CLK_PERIOD = 5.0;
    localparam BIT_TIME   = CPB * CLK_PERIOD;

    // ---------------- DUT signals ----------------
    reg  clk     = 1'b0;
    reg  rst_n   = 1'b0;
    reg  uart_rx = 1'b1;
    wire uart_tx;
    wire halted;

    // ---------------- clock & jitter ----------------
`ifdef JITTER
    real    jit;
    real    last_rise;
    real    period;
    real    pmin;
    real    pmax;
    integer seed = 7;
    integer nper = 0;

    initial begin
        pmin      = 100.0;
        pmax      = 0.0;
        last_rise = -1.0;
        forever begin
            jit = ($random(seed) % 301) / 1000.0;
            #(CLK_PERIOD / 2.0 + jit) clk = ~clk;
            if (clk) begin
                if (last_rise >= 0.0) begin
                    period = $realtime - last_rise;
                    if (period < pmin) begin
                        pmin = period;
                    end
                    if (period > pmax) begin
                        pmax = period;
                    end
                    if (nper < 12) begin
                        $display("JITTER period %0d = %0.3f ns", nper + 1, period);
                    end
                    nper = nper + 1;
                end
                last_rise = $realtime;
            end
        end
    end
`else
    always #(CLK_PERIOD / 2.0) clk = ~clk;
`endif

    // ---------------- DUT instantiation ----------------
`ifdef GATE_LEVEL
    risc8_uart_top dut (
`else
    risc8_uart_top #(.CLKS_PER_BIT(CPB)) dut (
`endif
        .clk     (clk),
        .rst_n   (rst_n),
        .uart_rx (uart_rx),
        .uart_tx (uart_tx),
        .halted  (halted)
    );

    // ---------------- UART TX monitor ----------------
    reg [7:0] rx_fifo [0:63];
    integer   rx_count = 0;
    reg [7:0] b;
    integer   i;

    initial begin : monitor
        forever begin
            @(negedge uart_tx);
            #(BIT_TIME * 1.5);
            for (i = 0; i < 8; i = i + 1) begin
                b[i] = uart_tx;
                #(BIT_TIME);
            end
            if (uart_tx !== 1'b1) begin
                $display("[ERROR] %0.2f ns | Bad UART stop bit", $realtime);
            end
            rx_fifo[rx_count] = b;
            rx_count = rx_count + 1;
            $display("  #%0d | %8.2f ns | HEX: 0x%02h | CHAR: '%s'",
                     rx_count, $realtime, b,
                     (b >= 8'h20 && b < 8'h7F) ? b : 8'h2E);
        end
    end

    // ---------------- stimulus tasks ----------------
    task send_byte(input [7:0] data);
        integer k;
        begin
            uart_rx = 1'b0;
            #(BIT_TIME);
            for (k = 0; k < 8; k = k + 1) begin
                uart_rx = data[k];
                #(BIT_TIME);
            end
            uart_rx = 1'b1;
            #(BIT_TIME);
        end
    endtask

    task wait_bytes(input integer n);
        integer guard;
        begin
            guard = 0;
            while (rx_count < n && guard < 40) begin
                #(BIT_TIME * 10);
                guard = guard + 1;
            end
        end
    endtask

    // ---------------- self-checking sequence ----------------
    integer   errors = 0;
    reg [7:0] expected [0:6];

    task check(input integer idx);
        begin
            if (rx_count <= idx) begin
                $display("[FAIL] Byte #%0d never arrived", idx + 1);
                errors = errors + 1;
            end else if (rx_fifo[idx] !== expected[idx]) begin
                $display("[FAIL] Byte #%0d = 0x%02h (expected 0x%02h)",
                         idx + 1, rx_fifo[idx], expected[idx]);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
`ifndef GATE_LEVEL
        $dumpfile("tb_risc8_uart.vcd");
        $dumpvars(0, tb_risc8_uart);
`endif
        $display("--------------------------------------------------");
        $display("  RISC8-UART SIMULATION LOG (200 MHz)");
        $display("--------------------------------------------------");

        expected[0] = "O";
        expected[1] = "K";
        expected[2] = "!";
        expected[3] = 8'h0D;
        expected[4] = 8'h0A;
        expected[5] = "A";
        expected[6] = "z";

        #(CLK_PERIOD * 10);
        rst_n = 1'b1;

        wait_bytes(5);
        for (i = 0; i < 5; i = i + 1) begin
            check(i);
        end

        send_byte("A");
        wait_bytes(6);
        send_byte("z");
        wait_bytes(7);
        check(5);
        check(6);

        if (halted) begin
            $display("[FAIL] CPU halted unexpectedly");
            errors = errors + 1;
        end

`ifdef JITTER
        $display("JITTER summary: %0d periods, shortest %0.3f ns, longest %0.3f ns (ideal 5.000)", nper, pmin, pmax);
`endif
        $display("--------------------------------------------------");
        if (errors == 0) begin
            $display("  RESULT: TEST PASSED (7/7 bytes verified)");
        end else begin
            $display("  RESULT: TEST FAILED (%0d errors)", errors);
        end
        $display("--------------------------------------------------");
        $finish;
    end

    // ---------------- safety timeout ----------------
    initial begin
        #(BIT_TIME * 10 * 200);
        $display("  RESULT: TEST FAILED (timeout)");
        $finish;
    end

endmodule