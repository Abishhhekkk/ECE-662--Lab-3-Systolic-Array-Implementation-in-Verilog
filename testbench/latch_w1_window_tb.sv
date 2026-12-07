
`timescale 1ns/1ps

module latch_w1_window_tb;
    logic clk = 0;
    logic rst_n = 0;

    logic signed [7:0] x_in, y_prev;
    logic signed [7:0] w1, w2, w3;
    logic signed [7:0] result;

    integer cycle = 0;
    integer i;
    integer csv;

    systolic_array_top dut (
        .clk(clk),
        .rst_n(rst_n),
        .x_in(x_in),
        .y_prev(y_prev),
        .w1(w1), .w2(w2), .w3(w3),
        .result(result)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("waveforms/impulse_response.vcd");
        $dumpvars(0, latch_w1_window_tb);

        csv = $fopen("reports/impulse_trace.csv", "w");
        if (csv == 0) begin
            $display("ERROR: Could not open impulse_trace.csv");
            $finish;
        end

        x_in = 0;
        y_prev = 0;
        w1 = 2;
        w2 = 3;
        w3 = 4;

        repeat (2) @(negedge clk);
        rst_n = 1;

        $fdisplay(csv, "# w1=2 w2=3 w3=4 DW=8");
        $fdisplay(csv, "mode,cycle,x_in,y_prev,y_out");

        for (i = 0; i < 12; i = i + 1) begin
            @(negedge clk);

            // Single impulse: x=5, followed by zeros.
            if (i == 0)
                x_in = 5;
            else
                x_in = 0;

            @(posedge clk);
            #1;
            cycle = cycle + 1;

            // Record the actual RTL output.
            $fdisplay(csv, "1,%0d,%0d,%0d,%0d",
                      cycle, x_in, y_prev, result);

            $display("Cycle %0d | x_in=%0d | RTL result=%0d",
                     cycle, x_in, result);
        end

        $fclose(csv);
        $finish;
    end
endmodule
