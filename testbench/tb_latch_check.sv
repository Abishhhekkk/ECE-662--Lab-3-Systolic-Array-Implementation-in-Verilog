// Part (c): self-checking testbench. Latency/tap model derived from the structure:
//   y_out(T) = y_prev(T-3) + w1*x(T-6) + w2*x(T-4) + w3*x(T-2)      (all values wrap to DATA_WIDTH)
// T = number of clock edges since reset release; y_out is sampled at the negedge, so it is stable.
`timescale 1ns/1ps
module tb_latch_check;
    parameter DW = 8;
    localparam NC = 48, PAD = 16, NA = NC + PAD;

    logic clk = 0, rst_n;
    logic signed [DW-1:0] x_in, y_prev, y_res, x_ign;
    logic signed [DW-1:0] w1 = 3, w2 = -2, w3 = 5;

    systolic_array_top #(DW) dut (.clk, .rst_n, .x_in, .y_prev, .w1, .w2, .w3, .result(y_res));
    always #5 clk = ~clk;

    int xs[NA], yp[NA], yo[NA], yo_m1[NA];
    int errors = 0, f;

    function automatic int tr(int v);               // wrap to signed DW bits
        logic signed [DW-1:0] t; t = v; return t;
    endfunction
    function automatic int gx(int i); return (i < 0 || i >= NA) ? 0 : xs[i]; endfunction
    function automatic int gy(int i); return (i < 0 || i >= NA) ? 0 : yp[i]; endfunction

    task automatic run(input int mode);
        int exp_v;
        rst_n = 0; x_in = 0; y_prev = 0;
        repeat (3) @(negedge clk);
        rst_n = 1;                                   // c = 0 starts at this negedge
        for (int c = 0; c < NC; c++) begin
            yo[c] = y_res;                           // state after c edges
            x_in = xs[c]; y_prev = yp[c];
            @(negedge clk);
        end
        for (int c = 0; c < NC; c++) begin
            exp_v = tr(gy(c-3) + w1*gx(c-6) + w2*gx(c-4) + w3*gx(c-2));
            if (yo[c] !== exp_v) begin
                errors++; $display("MODE%0d MISMATCH T=%0d got=%0d exp=%0d", mode, c, yo[c], exp_v);
            end
            $fdisplay(f, "%0d,%0d,%0d,%0d,%0d", mode, c, xs[c], yp[c], yo[c]);
        end
    endtask

    task automatic clear_arrays; foreach (xs[i]) begin xs[i]=0; yp[i]=0; end endtask

    initial begin
        $dumpfile("waveforms/latch_check.vcd");
        $dumpvars(0, tb_latch_check);
        f = $fopen("reports/latch_trace.csv", "w");
        $fdisplay(f, "# w1=%0d w2=%0d w3=%0d DW=%0d", w1, w2, w3, DW);
        $fdisplay(f, "mode,cycle,x_in,y_prev,y_out");

        // Mode 1: y_prev = 0, x streamed every cycle (outputs mix even/odd samples by design)
        clear_arrays();
        for (int c = 0; c < 30; c++) xs[c] = $urandom_range(0, 40) - 20;
        run(1);
        foreach (yo[i]) yo_m1[i] = yo[i];

        // Mode 2: previous results fed back through y_prev (same x)
        for (int c = 0; c < NA; c++) yp[c] = yo_m1[c];
        run(2);

        // Mode 3: two interleaved streams, A on even cycles, B on odd cycles, y_prev = 0
        begin
            int A[16], B[16], exp_v;
            clear_arrays();
            for (int n = 0; n < 16; n++) begin
                A[n] = (n < 12) ? $urandom_range(0, 40) - 20 : 0;
                B[n] = (n < 12) ? $urandom_range(0, 40) - 20 : 0;
                xs[2*n] = A[n]; xs[2*n+1] = B[n];
            end
            run(3);
            // Stream-level check: A_n result at T=2n+6, B_n result at T=2n+7
            for (int n = 0; n < 12; n++) begin
                exp_v = tr(w1*A[n] + w2*A[n+1] + w3*A[n+2]);
                if (yo[2*n+6] !== exp_v) begin errors++; $display("STREAM A n=%0d got=%0d exp=%0d", n, yo[2*n+6], exp_v); end
                exp_v = tr(w1*B[n] + w2*B[n+1] + w3*B[n+2]);
                if (yo[2*n+7] !== exp_v) begin errors++; $display("STREAM B n=%0d got=%0d exp=%0d", n, yo[2*n+7], exp_v); end
            end
        end
        $fclose(f);
        if (errors == 0) begin
            $display("PASS: all modes");
            $finish;
        end else begin
            $fatal(1, "FAIL: %0d errors", errors);
        end
    end
endmodule
