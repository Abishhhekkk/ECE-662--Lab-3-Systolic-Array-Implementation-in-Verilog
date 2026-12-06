
`timescale 1ns/1ps

module systolic_array_tb;

    parameter DATA_WIDTH = 8;

    logic clk;
    logic rst_n;

    logic signed [DATA_WIDTH-1:0] x_in;
    logic signed [DATA_WIDTH-1:0] y_prev;

    logic signed [DATA_WIDTH-1:0] w1, w2, w3;
    logic signed [DATA_WIDTH-1:0] result;

    // Reference pipeline state
    logic signed [7:0] xr1, xr2, xr3;
    logic signed [7:0] pr1, pr2, pr3;
    logic signed [7:0] yr1, yr2;

    // Reference next-state variables
    logic signed [7:0] nx1, nx2, nx3;
    logic signed [7:0] np1, np2, np3;
    logic signed [7:0] ny1, ny2, ny3;

    integer passed = 0;
    integer cycle = 0;

    // Device Under Test
    systolic_array_registered #(
        .DATA_WIDTH(DATA_WIDTH)
    ) DUT (
        .clk(clk),
        .rst_n(rst_n),
        .x_in(x_in),
        .y_prev(y_prev),
        .w1(w1),
        .w2(w2),
        .w3(w3),
        .result(result)
    );

    always #5 clk = ~clk;

    // One cycle of reference-model verification
    task automatic apply_cycle(
        input logic signed [7:0] x,
        input logic signed [7:0] yp
    );
        begin
            @(negedge clk);

            x_in = x;
            y_prev = yp;

            @(posedge clk);

            // Calculate next X pipeline state
            nx1 = xr2;
            nx2 = xr3;
            nx3 = x;

            // Calculate next multiplier state
            np1 = xr1 * w1;
            np2 = xr2 * w2;
            np3 = xr3 * w3;

            // Calculate next accumulation state
            ny1 = yp + pr1;
            ny2 = yr1 + pr2;
            ny3 = yr2 + pr3;

            #1;

            // Update reference state
            xr1 = nx1;
            xr2 = nx2;
            xr3 = nx3;

            pr1 = np1;
            pr2 = np2;
            pr3 = np3;

            yr1 = ny1;
            yr2 = ny2;

            cycle++;

            // Check X propagation
            if (DUT.x_s3 !== xr3 ||
                DUT.x_s2 !== xr2 ||
                DUT.x_s1 !== xr1) begin
                $fatal(1, "FAIL: X propagation at cycle %0d", cycle);
            end

            // Check final Y result
            if (result !== ny3) begin
                $fatal(1,
                    "FAIL: Cycle %0d Expected=%0d Actual=%0d",
                    cycle, ny3, result);
            end

            passed++;

            $display(
                "PASS: Cycle %0d | X3=%0d X2=%0d X1=%0d | Result=%0d",
                cycle, xr3, xr2, xr1, result
            );
        end
    endtask

    initial begin

    $dumpfile("simulation/array_waveform.vcd");
    $dumpvars(0, systolic_array_tb);

        clk = 0;
        rst_n = 0;

        x_in = 0;
        y_prev = 0;

        // Fixed weights
        w1 = 2;
        w2 = 3;
        w3 = 4;

        // Initialize reference state
        xr1 = 0;
        xr2 = 0;
        xr3 = 0;

        pr1 = 0;
        pr2 = 0;
        pr3 = 0;

        yr1 = 0;
        yr2 = 0;

        repeat (2) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        $display("--------------------------------");
        $display(" THREE-SLICE ARRAY TESTBENCH");
        $display("--------------------------------");

        // Scenario 1: Y_prev = 0
        apply_cycle(5, 0);
        apply_cycle(3, 0);
        apply_cycle(-2, 0);
        apply_cycle(0, 0);
        apply_cycle(0, 0);
        apply_cycle(0, 0);
        apply_cycle(0, 0);
        apply_cycle(0, 0);

        // Scenario 2: Previous-result feedback
        apply_cycle(2, 10);
        apply_cycle(0, -5);
        apply_cycle(0, 0);
        apply_cycle(0, 0);
        apply_cycle(0, 0);

        // Scenario 3: Two interleaved input streams
        apply_cycle(4, 0);
        apply_cycle(-3, 0);
        apply_cycle(2, 0);
        apply_cycle(5, 0);
        apply_cycle(0, 0);
        apply_cycle(0, 0);
        apply_cycle(0, 0);
        apply_cycle(0, 0);

        $display("--------------------------------");
        $display("ARRAY CYCLES PASSED: %0d", passed);
        $display("ALL ARRAY TESTS COMPLETED");
        $display("--------------------------------");

        $finish;
    end

endmodule
