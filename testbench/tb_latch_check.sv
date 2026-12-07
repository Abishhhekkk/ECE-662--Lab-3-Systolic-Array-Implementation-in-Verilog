
// Part (c): Self-checking W1 systolic array testbench
// Modes:
//   1. y_prev = 0
//   2. Previous-result feedback
//   3. Two independent interleaved streams
//
// Latency model:
// y_out(T) = y_prev(T-3)
//          + w1*x(T-6) + w2*x(T-4) + w3*x(T-2)
//
// All arithmetic wraps to DATA_WIDTH bits.

`timescale 1ns/1ps

module tb_latch_check;

    parameter DW = 8;
    localparam NC = 48, PAD = 16, NA = NC + PAD;

    logic clk = 0, rst_n;
    logic signed [DW-1:0] x_in, y_prev, y_res, x_ign;
    logic signed [DW-1:0] w1 = 3, w2 = -2, w3 = 5;

    systolic_array_top #(DW) dut (
        .clk(clk),
        .rst_n(rst_n),
        .x_in(x_in),
        .y_prev(y_prev),
        .w1(w1),
        .w2(w2),
        .w3(w3),
        .result(y_res)
    );

    always #5 clk = ~clk;

    int xs[NA], yp[NA], yo[NA], yo_m1[NA];
    int errors = 0;
    int f;
    int errors_before;

    // Signed wrap to DW bits
    function automatic int tr(input int v);
        logic signed [DW-1:0] t;
        t = v;
        return t;
    endfunction

    function automatic int gx(input int i);
        return (i < 0 || i >= NA) ? 0 : xs[i];
    endfunction

    function automatic int gy(input int i);
        return (i < 0 || i >= NA) ? 0 : yp[i];
    endfunction

    // Run one operating mode and compare every cycle.
    task automatic run(input int mode);
        int exp_v;

        rst_n = 0;
        x_in = 0;
        y_prev = 0;

        repeat (3) @(negedge clk);

        rst_n = 1;

        for (int c = 0; c < NC; c++) begin
            yo[c] = y_res;
            x_in = xs[c];
            y_prev = yp[c];
            @(negedge clk);
        end

        for (int c = 0; c < NC; c++) begin
            exp_v = tr(
                gy(c-3)
                + w1*gx(c-6)
                + w2*gx(c-4)
                + w3*gx(c-2)
            );

            if (yo[c] !== exp_v) begin
                errors++;
                $display(
                    "MODE%0d MISMATCH T=%0d got=%0d exp=%0d",
                    mode, c, yo[c], exp_v
                );
            end

            $fdisplay(
                f, "%0d,%0d,%0d,%0d,%0d",
                mode, c, xs[c], yp[c], yo[c]
            );
        end
    endtask

    // Clear input arrays between independent test modes.
    task automatic clear_arrays;
        foreach (xs[i]) begin
            xs[i] = 0;
            yp[i] = 0;
        end
    endtask

    initial begin

        $dumpfile("waveforms/latch_check.vcd");
        $dumpvars(0, tb_latch_check);

        f = $fopen("reports/latch_trace.csv", "w");

        if (f == 0)
            $fatal(1, "ERROR: Could not open reports/latch_trace.csv");

        $fdisplay(
            f, "# w1=%0d w2=%0d w3=%0d DW=%0d",
            w1, w2, w3, DW
        );

        $fdisplay(f, "mode,cycle,x_in,y_prev,y_out");

        // ==========================================
        // MODE 1: Y_PREV = 0
        // ==========================================

        $display("");
        $display("========================================");
        $display("MODE 1: Y_PREV = 0");
        $display("========================================");

        clear_arrays();

        for (int c = 0; c < 30; c++)
            xs[c] = $urandom_range(0, 40) - 20;

        errors_before = errors;

        run(1);

        if (errors == errors_before)
            $display("MODE 1: PASS");
        else
            $display("MODE 1: FAIL (%0d errors)", errors-errors_before);

        foreach (yo[i])
            yo_m1[i] = yo[i];

        // ==========================================
        // MODE 2: PREVIOUS-RESULT FEEDBACK
        // ==========================================

        $display("");
        $display("========================================");
        $display("MODE 2: PREVIOUS-RESULT FEEDBACK");
        $display("========================================");

        for (int c = 0; c < NA; c++)
            yp[c] = yo_m1[c];

        errors_before = errors;

        run(2);

        if (errors == errors_before)
            $display("MODE 2: PASS");
        else
            $display("MODE 2: FAIL (%0d errors)", errors-errors_before);

        // ==========================================
        // MODE 3: TWO INTERLEAVED STREAMS
        // ==========================================

        $display("");
        $display("========================================");
        $display("MODE 3: TWO INTERLEAVED STREAMS");
        $display("========================================");

        errors_before = errors;

        begin
            int A[16], B[16], exp_v;

            clear_arrays();

            for (int n = 0; n < 16; n++) begin

                A[n] = (n < 12)
                    ? $urandom_range(0, 40) - 20 : 0;

                B[n] = (n < 12)
                    ? $urandom_range(0, 40) - 20 : 0;

                xs[2*n]   = A[n];
                xs[2*n+1] = B[n];

            end

            run(3);

            // Additional independent stream checks.
            // A and B are checked separately.

            for (int n = 0; n < 12; n++) begin

                exp_v = tr(
                    w1*A[n] + w2*A[n+1] + w3*A[n+2]
                );

                if (yo[2*n+6] !== exp_v) begin
                    errors++;
                    $display(
                        "STREAM A MISMATCH n=%0d got=%0d exp=%0d",
                        n, yo[2*n+6], exp_v
                    );
                end

                exp_v = tr(
                    w1*B[n] + w2*B[n+1] + w3*B[n+2]
                );

                if (yo[2*n+7] !== exp_v) begin
                    errors++;
                    $display(
                        "STREAM B MISMATCH n=%0d got=%0d exp=%0d",
                        n, yo[2*n+7], exp_v
                    );
                end

            end
        end

        if (errors == errors_before)
            $display("MODE 3: PASS");
        else
            $display("MODE 3: FAIL (%0d errors)", errors-errors_before);

        // ==========================================
        // FINAL SUMMARY
        // ==========================================

        $fclose(f);

        $display("");
        $display("========================================");

        if (errors == 0) begin
            $display("ALL THREE MODES: PASS");
            $display("TOTAL ERRORS: 0");
            $display("OVERALL RESULT: PASS");
            $display("========================================");
            $finish;
        end
        else begin
            $display("OVERALL RESULT: FAIL");
            $display("TOTAL ERRORS: %0d", errors);
            $display("========================================");
            $fatal(1, "Verification failed");
        end

    end

endmodule
