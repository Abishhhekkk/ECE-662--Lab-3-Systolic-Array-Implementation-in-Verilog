
`timescale 1ns/1ps

module systolic_array_latch_tb;

    parameter DATA_WIDTH = 8;

    logic clk;
    logic rst_n;

    logic signed [DATA_WIDTH-1:0] x_in;
    logic signed [DATA_WIDTH-1:0] y_prev;

    logic signed [DATA_WIDTH-1:0] w1, w2, w3;
    logic signed [DATA_WIDTH-1:0] result;

    logic signed [7:0] ref_x3, ref_x2, ref_x1;
    logic signed [7:0] ref_y1, ref_y2, ref_y3;

    logic signed [7:0] feedback_seed;

    integer passed = 0;
    integer failed = 0;

    integer mode3_cycle = 0;

    // DUT
    systolic_array_latch #(
        .DATA_WIDTH(DATA_WIDTH)
    ) dut (
        .clk(clk),
        .rst_n(rst_n),
        .x_in(x_in),
        .y_prev(y_prev),
        .w1(w1),
        .w2(w2),
        .w3(w3),
        .result(result)
    );

    // Clock
    initial clk = 0;
    always #5 clk = ~clk;

    // Check task
    task automatic check_value(
        input string test_name,
        input logic signed [7:0] actual,
        input logic signed [7:0] expected
    );
        begin
            if (actual === expected) begin
                $display("[PASS] %s | Actual=%0d Expected=%0d",
                         test_name, actual, expected);
                passed = passed + 1;
            end else begin
                $display("[FAIL] %s | Actual=%0d Expected=%0d",
                         test_name, actual, expected);
                failed = failed + 1;
            end
        end
    endtask

    // Cycle-accurate reference model
    always @(posedge clk) begin
        if (!rst_n) begin
            ref_x3 <= 0;
            ref_x2 <= 0;
            ref_x1 <= 0;

            ref_y1 <= 0;
            ref_y2 <= 0;
            ref_y3 <= 0;
        end else begin
            ref_x3 <= x_in;
            ref_x2 <= ref_x3;
            ref_x1 <= ref_x2;

            ref_y1 <= y_prev + (ref_x1 * w1);
            ref_y2 <= ref_y1 + (ref_x2 * w2);
            ref_y3 <= ref_y2 + (ref_x3 * w3);
        end

        #1;

        if (rst_n) begin
            check_value("Slice 3 X", dut.slice3.x_reg, ref_x3);
            check_value("Slice 2 X", dut.slice2.x_reg, ref_x2);
            check_value("Slice 1 X", dut.slice1.x_reg, ref_x1);

            check_value("Slice 1 Y", dut.slice1.y_out, ref_y1);
            check_value("Slice 2 Y", dut.slice2.y_out, ref_y2);
            check_value("Final Result", result, ref_y3);
        end
    end

    // Product checks
    always @(negedge clk) begin
        #1;

        if (rst_n) begin
            check_value(
                "Slice 1 product",
                dut.slice1.product_latch,
                $signed(dut.slice1.x_reg) * $signed(w1)
            );

            check_value(
                "Slice 2 product",
                dut.slice2.product_latch,
                $signed(dut.slice2.x_reg) * $signed(w2)
            );

            check_value(
                "Slice 3 product",
                dut.slice3.product_latch,
                $signed(dut.slice3.x_reg) * $signed(w3)
            );
        end
    end

    // Main test sequence
    initial begin

        $dumpfile("simulation/latch_array.vcd");
        $dumpvars(0, systolic_array_latch_tb);

        rst_n = 0;
        x_in = 0;
        y_prev = 0;

        w1 = 2;
        w2 = 3;
        w3 = 4;

        ref_x3 = 0;
        ref_x2 = 0;
        ref_x1 = 0;

        ref_y1 = 0;
        ref_y2 = 0;
        ref_y3 = 0;

        feedback_seed = 0;

        // Initial reset
        #1;

        check_value("Reset Slice 1 X", dut.slice1.x_reg, 0);
        check_value("Reset Slice 2 X", dut.slice2.x_reg, 0);
        check_value("Reset Slice 3 X", dut.slice3.x_reg, 0);

        check_value("Reset Slice 1 Y", dut.slice1.y_out, 0);
        check_value("Reset Slice 2 Y", dut.slice2.y_out, 0);
        check_value("Reset Result", result, 0);

        repeat (2) @(negedge clk);
        rst_n = 1;

        // ============================================
        // MODE 1: Yprev = 0
        // ============================================

        $display("\n================================");
        $display("MODE 1: ZERO PREVIOUS ACCUMULATION");
        $display("================================");

        y_prev = 0;

        @(negedge clk); x_in = 5;
        @(negedge clk); x_in = 6;
        @(negedge clk); x_in = 7;
        @(negedge clk); x_in = 8;
        @(negedge clk); x_in = 0;

        repeat (8) @(negedge clk);

        // Directed steady-state test
        rst_n = 0;
        x_in = 0;
        y_prev = 0;

        repeat (2) @(negedge clk);
        rst_n = 1;

        x_in = 5;

        repeat (8) @(negedge clk);

        check_value("Mode 1 Slice 1 Y", dut.slice1.y_out, 10);
        check_value("Mode 1 Slice 2 Y", dut.slice2.y_out, 25);
        check_value("Mode 1 Final Result", result, 45);

        feedback_seed = result;

        // ============================================
        // MODE 2: FEEDBACK
        // ============================================

        $display("\n================================");
        $display("MODE 2: PREVIOUS OUTPUT FEEDBACK");
        $display("================================");

        rst_n = 0;
        x_in = 0;
        y_prev = 0;

        repeat (2) @(negedge clk);
        rst_n = 1;

        y_prev = feedback_seed;
        x_in = 5;

        repeat (8) @(negedge clk);

        check_value("Mode 2 Slice 1 Y", dut.slice1.y_out, 55);
        check_value("Mode 2 Slice 2 Y", dut.slice2.y_out, 70);
        check_value("Mode 2 Final Result", result, 90);

        // ============================================
        // MODE 3: TWO INTERLEAVED INPUT STREAMS
        // ============================================

        $display("\n================================");
        $display("MODE 3: INTERLEAVED INPUT STREAMS");
        $display("================================");

        // Reset all pipeline registers
        rst_n = 0;
        x_in = 0;
        y_prev = 0;

        repeat (2) @(negedge clk);
        rst_n = 1;

        y_prev = 0;

        // Stream A = 5, 6, 7
        // Stream B = 2, 3, 4
        // Interleaved input = 5, 2, 6, 3, 7, 4

        $display("Stream A: 5, 6, 7");
        $display("Stream B: 2, 3, 4");
        $display("Interleaved sequence: 5, 2, 6, 3, 7, 4");

        @(negedge clk); x_in = 5;
        @(negedge clk); x_in = 2;
        @(negedge clk); x_in = 6;
        @(negedge clk); x_in = 3;
        @(negedge clk); x_in = 7;
        @(negedge clk); x_in = 4;

        // Drain pipeline
        @(negedge clk); x_in = 0;
        repeat (8) @(negedge clk);

        // Confirm final pipeline has drained
        check_value("Mode 3 Slice 1 X drained",
                    dut.slice1.x_reg, 0);

        check_value("Mode 3 Slice 2 X drained",
                    dut.slice2.x_reg, 0);

        check_value("Mode 3 Slice 3 X drained",
                    dut.slice3.x_reg, 0);

        check_value("Mode 3 Slice 1 Y drained",
                    dut.slice1.y_out, 0);

        check_value("Mode 3 Slice 2 Y drained",
                    dut.slice2.y_out, 0);

        check_value("Mode 3 Final Result drained",
                    result, 0);

        // ============================================
        // SUMMARY
        // ============================================

        $display("\n================================");
        $display("ALL THREE MODES TEST SUMMARY");
        $display("Passed: %0d", passed);
        $display("Failed: %0d", failed);
        $display("================================");

        if (failed == 0)
            $display("ALL THREE MODE CHECKS PASSED");
        else
            $display("SOME CHECKS FAILED");

        $finish;
    end

endmodule
