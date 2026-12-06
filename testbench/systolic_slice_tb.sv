
`timescale 1ns/1ps

module systolic_slice_tb;

    parameter DATA_WIDTH = 8;

    logic clk;
    logic rst_n;

    logic signed [DATA_WIDTH-1:0] x_in;
    logic signed [DATA_WIDTH-1:0] w_in;
    logic signed [DATA_WIDTH-1:0] y_in;

    logic signed [DATA_WIDTH-1:0] x_out;
    logic signed [DATA_WIDTH-1:0] y_out;

    integer tests_passed = 0;

    // Device Under Test
    systolic_slice_registered #(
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

    // 10 ns clock period
    always #5 clk = ~clk;

    // Reset task
    task automatic reset_dut;
        begin
            @(negedge clk);
            rst_n = 0;
            x_in = 0;
            w_in = 0;
            y_in = 0;

            #1;
            if (x_out !== 0 || y_out !== 0)
                $fatal(1, "FAIL: Reset");

            @(negedge clk);
            rst_n = 1;
        end
    endtask

    // MAC verification task
    task automatic check_mac(
        input integer x,
        input integer w,
        input integer acc,
        input integer expected
    );
        begin
            reset_dut();

            // Drive inputs before first active edge
            @(negedge clk);
            x_in = x;
            w_in = w;
            y_in = acc;

            // Stage 1: X register
            @(posedge clk);
            #1;

            if (x_out !== x)
                $fatal(1, "FAIL: X pipeline");

            // Stage 2: Multiplier register
            @(negedge clk);
            x_in = 0;

            @(posedge clk);
            #1;

            // Stage 3: Accumulation register
            @(posedge clk);
            #1;

            if (y_out !== expected)
                $fatal(1,
                    "FAIL: X=%0d W=%0d Y_in=%0d Expected=%0d Got=%0d",
                    x, w, acc, expected, y_out);

            tests_passed = tests_passed + 1;

            $display("PASS: X=%0d W=%0d Y_in=%0d Y_out=%0d",
                     x, w, acc, y_out);
        end
    endtask

    initial begin

        clk   = 0;
        rst_n = 0;

        x_in = 0;
        w_in = 0;
        y_in = 0;

        $display("----------------------------------");
        $display(" SYSTOLIC SLICE TESTBENCH");
        $display("----------------------------------");

        // Reset verification
        reset_dut();
        $display("PASS: Reset verification");

        // Signed arithmetic tests
        check_mac( 5,  3,  0,  15);
        check_mac(-5,  3,  0, -15);
        check_mac( 5, -3,  0, -15);
        check_mac(-5, -3,  0,  15);

        // Accumulation test
        check_mac(5, 3, 10, 25);

        $display("----------------------------------");
        $display("Tests passed: %0d / 5", tests_passed);
        $display("ALL TESTS COMPLETED");
        $display("----------------------------------");

        $finish;
    end

endmodule
