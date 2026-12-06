
`timescale 1ns/1ps

module systolic_array_aligned_tb;

    parameter DATA_WIDTH = 8;
    parameter LATENCY = 6;

    logic clk;
    logic rst_n;

    logic signed [DATA_WIDTH-1:0] x_in;
    logic signed [DATA_WIDTH-1:0] y_prev;

    logic signed [DATA_WIDTH-1:0] w1, w2, w3;
    logic signed [DATA_WIDTH-1:0] result;

    integer cycle = 0;
    integer checks_passed = 0;

    logic signed [7:0] expected_at [0:127];

    // Device Under Test
    systolic_array_aligned #(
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

    // Independent mathematical reference.
    // Result intentionally wraps to signed 8-bit.
    function automatic logic signed [7:0] reference_dot(
        input logic signed [7:0] x
    );
        logic signed [15:0] full_result;
        begin
            full_result = x * 16'sd9;
            reference_dot = full_result[7:0];
        end
    endfunction

    // Drive one input and check the output at the
    // expected six-cycle latency.
    task automatic send_and_check(
        input logic signed [7:0] x
    );

        integer next_cycle;

        begin
            next_cycle = cycle + 1;

            expected_at[next_cycle + LATENCY] =
                reference_dot(x);

            @(negedge clk);
            x_in = x;

            @(posedge clk);
            #1;

            cycle = next_cycle;

            if (cycle >= LATENCY + 1) begin

                if (result !== expected_at[cycle]) begin

                    $display("FAIL: Cycle %0d", cycle);
                    $display("Expected: %0d", expected_at[cycle]);
                    $display("Actual:   %0d", result);

                    $fatal(1, "RTL VERIFICATION FAILED");
                end

                checks_passed++;

                $display(
                    "PASS: Cycle %0d | Expected=%0d | Actual=%0d",
                    cycle,
                    expected_at[cycle],
                    result
                );

            end
        end
    endtask

    // Reset and clear reference pipeline.
    task automatic reset_dut;

        integer i;

        begin
            @(negedge clk);

            rst_n = 0;
            x_in = 0;
            y_prev = 0;

            repeat (2) begin
                @(posedge clk);
                #1;

                if (result !== 0)
                    $fatal(1, "FAIL: Reset verification");
            end

            @(negedge clk);

            rst_n = 1;
            cycle = 0;

            for (i = 0; i < 128; i = i + 1)
                expected_at[i] = 0;

            $display("PASS: Reset verification");
        end
    endtask

    initial begin

        $dumpfile("simulation/aligned_waveform.vcd");
        $dumpvars(0, systolic_array_aligned_tb);

        clk = 0;
        rst_n = 0;

        x_in = 0;
        y_prev = 0;

        w1 = 2;
        w2 = 3;
        w3 = 4;

        reset_dut();

        $display("----------------------------------------");
        $display("SELF-CHECKING ALIGNED ARRAY TESTBENCH");
        $display("----------------------------------------");

        // TEST 1: Single impulse
        $display("\nTEST 1: SINGLE IMPULSE");

        send_and_check(5);

        repeat (6)
            send_and_check(0);

        // TEST 2: Interleaved streams
        reset_dut();

        $display("\nTEST 2: INTERLEAVED STREAMS");

        send_and_check(5);
        send_and_check(4);
        send_and_check(2);
        send_and_check(-1);
        send_and_check(-3);
        send_and_check(6);

        repeat (6)
            send_and_check(0);

        // TEST 3: Signed arithmetic and overflow
        reset_dut();

        $display("\nTEST 3: SIGNED ARITHMETIC");

        send_and_check(-5);
        send_and_check(20);
        send_and_check(-20);
        send_and_check(127);
        send_and_check(-128);

        repeat (6)
            send_and_check(0);

        // FINAL SUMMARY
        $display("\n----------------------------------------");
        $display("TOTAL OUTPUT CHECKS PASSED: %0d", checks_passed);
        $display("ALL RTL VERIFICATION TESTS PASSED");
        $display("----------------------------------------");

        $finish;

    end

endmodule

