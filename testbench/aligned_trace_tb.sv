
`timescale 1ns/1ps

module aligned_trace_tb;

    logic clk = 0;
    logic rst_n = 0;

    logic signed [7:0] x_in = 0;
    logic signed [7:0] y_prev = 0;

    logic signed [7:0] w1 = 2;
    logic signed [7:0] w2 = 3;
    logic signed [7:0] w3 = 4;

    logic signed [7:0] result;

    systolic_array_aligned DUT (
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

    integer cycle = 0;
    integer i;

    task automatic reset_array;
        begin
            @(negedge clk);
            rst_n = 0;
            x_in = 0;

            repeat (2) @(posedge clk);

            @(negedge clk);
            rst_n = 1;
            cycle = 0;
        end
    endtask

    task automatic drive_and_trace(input integer value);
        begin
            @(negedge clk);
            x_in = value;

            @(posedge clk);
            #1;
            cycle = cycle + 1;

            $display(
                "%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d",
                cycle,
                value,
                DUT.slice1.x_reg,
                DUT.slice2.x_reg,
                DUT.slice3.x_reg,
                DUT.slice1.y_out,
                DUT.slice2.y_out,
                DUT.slice3.y_out
            );
        end
    endtask

    initial begin
        $dumpfile("waveforms/aligned_trace.vcd");
        $dumpvars(0, aligned_trace_tb);

        reset_array();
        $display("IMPULSE");
        $display("cycle,x_in,x1,x2,x3,y1,y2,y3");

        drive_and_trace(5);
        for (i = 0; i < 9; i = i + 1)
            drive_and_trace(0);

        reset_array();
        $display("INTERLEAVED");
        $display("cycle,x_in,x1,x2,x3,y1,y2,y3");

        drive_and_trace(5);
        drive_and_trace(4);
        drive_and_trace(2);
        drive_and_trace(-1);
        drive_and_trace(-3);
        drive_and_trace(6);

        for (i = 0; i < 6; i = i + 1)
            drive_and_trace(0);

        reset_array();
        $display("SIGNED");
        $display("cycle,x_in,x1,x2,x3,y1,y2,y3");

        drive_and_trace(-5);
        drive_and_trace(20);
        drive_and_trace(-20);
        drive_and_trace(127);
        drive_and_trace(-128);

        for (i = 0; i < 6; i = i + 1)
            drive_and_trace(0);

        $finish;
    end

endmodule
