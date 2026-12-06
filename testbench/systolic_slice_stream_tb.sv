
`timescale 1ns/1ps

module systolic_slice_stream_tb;

    parameter DATA_WIDTH = 8;

    logic clk;
    logic rst_n;

    logic signed [DATA_WIDTH-1:0] x_in;
    logic signed [DATA_WIDTH-1:0] w_in;
    logic signed [DATA_WIDTH-1:0] y_in;

    logic signed [DATA_WIDTH-1:0] x_out;
    logic signed [DATA_WIDTH-1:0] y_out;

    integer passed = 0;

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

    // 10 ns clock
    always #5 clk = ~clk;

    task automatic check_output(
        input integer expected_x,
        input integer expected_y,
        input string test_name
    );
        begin
            @(posedge clk);
            #1;

            if (x_out !== expected_x ||
                y_out !== expected_y) begin

                $display("FAIL: %s", test_name);
                $display("Expected X=%0d Y=%0d",
                         expected_x, expected_y);
                $display("Actual   X=%0d Y=%0d",
                         x_out, y_out);

                $fatal(1);
            end

            passed++;
            $display("PASS: %s | X=%0d Y=%0d",
                     test_name, x_out, y_out);
        end
    endtask

    initial begin

        clk = 0;
        rst_n = 0;

        x_in = 0;
        w_in = 0;
        y_in = 0;

        // Initial reset
        repeat (2) @(posedge clk);
        @(negedge clk);
        rst_n = 1;

        // Stream 1: consecutive inputs
        w_in = 3;

        @(negedge clk);
        x_in = 2;
        check_output(2, 0, "Stream cycle 1");

        @(negedge clk);
        x_in = -3;
        check_output(-3, 0, "Stream cycle 2");

        @(negedge clk);
        x_in = 4;
        check_output(4, 6, "Stream cycle 3");

        // Flush pipeline
        @(negedge clk);
        x_in = 0;
        check_output(0, -9, "Pipeline flush 1");

        @(negedge clk);
        check_output(0, 12, "Pipeline flush 2");

        $display("--------------------------------");
        $display("STREAM TESTS: %0d / 5", passed);
        $display("STREAM VERIFICATION COMPLETED");
        $display("--------------------------------");

        $finish;

    end

endmodule
