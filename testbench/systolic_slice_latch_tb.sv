
`timescale 1ns/1ps

module systolic_slice_latch_tb;

    parameter DATA_WIDTH = 8;

    logic clk;
    logic rst_n;

    logic signed [DATA_WIDTH-1:0] x_in;
    logic signed [DATA_WIDTH-1:0] w_in;
    logic signed [DATA_WIDTH-1:0] y_in;

    logic signed [DATA_WIDTH-1:0] x_out;
    logic signed [DATA_WIDTH-1:0] y_out;

    integer passed = 0;

    // Device Under Test
    systolic_slice_latch #(
        .DATA_WIDTH(DATA_WIDTH)
    ) DUT (
        .clk(clk),
        .rst_n(rst_n),
        .x_in(x_in),
        .w_in(w_in),
        .y_in(y_in),
        .x_out(x_out),
        .y_out(y_out)
    );

    always #5 clk = ~clk;

    // Self-checking task
    task automatic check(
        input logic condition,
        input string description
    );
        begin
            if (condition) begin
                $display("PASS: %s", description);
                passed++;
            end
            else begin
                $display("FAIL: %s", description);
                $fatal(1, "LATCH PE TEST FAILED");
            end
        end
    endtask

    initial begin

        $dumpfile("simulation/latch_pe_waveform.vcd");
        $dumpvars(0, systolic_slice_latch_tb);

        clk = 0;
        rst_n = 0;

        x_in = 0;
        w_in = 3;
        y_in = 0;

        $display("--------------------------------");
        $display("LATCH-BASED PE TESTBENCH");
        $display("--------------------------------");

        // TEST 1: Reset
        #2;

        check(x_out == 0, "X reset");
        check(y_out == 0, "Y reset");
        check(DUT.product_latch == 0, "Product latch reset");

        // Release reset
        rst_n = 1;

        // TEST 2: X flip-flop
        @(negedge clk);
        x_in = 5;

        @(posedge clk);
        #1;

        check(x_out == 5, "X flip-flop captures input");

        // Active-low latch is opaque during HIGH
        check(DUT.product_latch == 0,
              "Product latch holds during HIGH phase");

        // TEST 3: Latch transparency during LOW
        @(negedge clk);
        #1;

        check(DUT.product_latch == 15,
              "Product latch captures 5 x 3");

        // Change weight while latch is transparent
        w_in = 4;
        #1;

        check(DUT.product_latch == 20,
              "Product latch follows multiplier output");

        // TEST 4: Latch closes during HIGH
        y_in = 10;

        @(posedge clk);
        #1;

        // Change weight AFTER latch has closed
        w_in = 7;
        #1;

        check(DUT.product_latch == 20,
              "Product latch holds during HIGH phase");

        check(y_out == 30,
              "Y flip-flop captures accumulation");

        // TEST 5: Reset assertion
        @(negedge clk);
        rst_n = 0;
        #1;

        check(x_out == 0, "X reset assertion");
        check(y_out == 0, "Y reset assertion");
        check(DUT.product_latch == 0,
              "Product latch reset assertion");

        // FINAL SUMMARY
        $display("--------------------------------");
        $display("LATCH PE TESTS PASSED: %0d", passed);
        $display("ALL LATCH PE TESTS COMPLETED");
        $display("--------------------------------");

        $finish;

    end

endmodule
