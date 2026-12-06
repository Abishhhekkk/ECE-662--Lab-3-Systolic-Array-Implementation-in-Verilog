
`timescale 1ns/1ps

module w1_independent_tb;

    logic clk = 0;
    logic rst_n = 0;

    logic signed [7:0] x_in;
    logic signed [7:0] y_prev;
    logic signed [7:0] w1 = 2;
    logic signed [7:0] w2 = 3;
    logic signed [7:0] w3 = 4;
    logic signed [7:0] result;

    integer inputs [0:31];
    integer prevs [0:31];

    integer cycle;
    integer expected;
    integer passed = 0;
    integer failed = 0;

    systolic_array_latch dut (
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

    function automatic integer wrap8(input integer value);
        integer temp;
        begin
            temp = value & 255;
            if (temp >= 128)
                temp = temp - 256;
            wrap8 = temp;
        end
    endfunction

    task automatic run_test(input integer test_number);
        begin
            // Reset between test scenarios.
            rst_n = 0;
            x_in = 0;
            y_prev = 0;

            repeat (2) @(negedge clk);
            rst_n = 1;

            for (cycle = 1; cycle <= 14; cycle = cycle + 1) begin
                @(negedge clk);

                // Interleaved input streams:
                // Stream A: 5, 7, -2, 4, 1, 0, 0
                // Stream B: 6, 8,  0,-3, 2, 0, 0

                case (cycle)
                    1:  inputs[cycle-1] = 5;
                    2:  inputs[cycle-1] = 6;
                    3:  inputs[cycle-1] = 7;
                    4:  inputs[cycle-1] = 8;
                    5:  inputs[cycle-1] = -2;
                    6:  inputs[cycle-1] = 0;
                    7:  inputs[cycle-1] = 4;
                    8:  inputs[cycle-1] = -3;
                    9:  inputs[cycle-1] = 1;
                    10: inputs[cycle-1] = 2;
                    default: inputs[cycle-1] = 0;
                endcase

                // Test 1: zero previous accumulation.
                // Test 2: varying previous accumulation.
                if (test_number == 1)
                    prevs[cycle-1] = 0;
                else
                    prevs[cycle-1] = (cycle % 3) - 1;

                x_in = inputs[cycle-1];
                y_prev = prevs[cycle-1];

                @(posedge clk);
                #1;

                // Independent cycle-accurate W1 reference.
                expected = 0;

                // Slice 3 contribution.
                if (cycle >= 2)
                    expected = expected + 4 * inputs[cycle-2];

                // Slice 2 contribution.
                if (cycle >= 4)
                    expected = expected + 3 * inputs[cycle-4];

                // Slice 1 contribution.
                if (cycle >= 6)
                    expected = expected + 2 * inputs[cycle-6];

                // Previous accumulation contribution.
                // Y_PREV passes through three registered Y stages.
                if (cycle >= 3)
                    expected = expected + prevs[cycle-3];

                expected = wrap8(expected);

                if ($signed(result) === expected) begin
                    passed = passed + 1;
                    $display(
                        "PASS | Test %0d | Cycle %0d | Expected=%0d | Actual=%0d",
                        test_number, cycle, expected, $signed(result)
                    );
                end
                else begin
                    failed = failed + 1;
                    $display(
                        "FAIL | Test %0d | Cycle %0d | Expected=%0d | Actual=%0d",
                        test_number, cycle, expected, $signed(result)
                    );
                end
            end
        end
    endtask

    initial begin
        x_in = 0;
        y_prev = 0;

        $display("========================================");
        $display("INDEPENDENT W1 LATCH ARRAY VERIFICATION");
        $display("========================================");

        $display("TEST 1: ZERO Y_PREV");
        run_test(1);

        $display("----------------------------------------");
        $display("TEST 2: NONZERO Y_PREV");
        run_test(2);

        $display("========================================");
        $display("TOTAL PASSED: %0d", passed);
        $display("TOTAL FAILED: %0d", failed);
        $display("========================================");

        if (failed != 0)
            $fatal(1, "W1 verification FAILED");

        $display("ALL INDEPENDENT W1 CHECKS PASSED");
        $finish;
    end

endmodule
