
`timescale 1ns/1ps

module aligned_feedback_tb;

    logic clk = 0;
    logic rst_n = 0;

    logic signed [7:0] x_in = 0;
    logic signed [7:0] w1 = 2;
    logic signed [7:0] w2 = 3;
    logic signed [7:0] w3 = 4;

    logic signed [7:0] result;
    wire signed [7:0] y_prev;

    // Feed the previous registered output back into Yprev.
    assign y_prev = result;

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
    logic signed [7:0] feedback_used;

    task automatic drive_and_trace(input integer value);
        begin
            @(negedge clk);
            x_in = value;

            @(posedge clk);
            feedback_used = y_prev;
            #1;
            cycle = cycle + 1;

            $display(
                "%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d",
                cycle,
                value,
                feedback_used,
                DUT.slice1.y_out,
                DUT.slice2.y_out,
                DUT.slice3.y_out,
                DUT.slice1.x_reg,
                DUT.slice2.x_reg,
                DUT.slice3.x_reg
            );
        end
    endtask

    initial begin
        $dumpfile("waveforms/aligned_feedback.vcd");
        $dumpvars(0, aligned_feedback_tb);

        repeat (2) @(posedge clk);
        #1;
        rst_n = 1;

        $display("cycle,x_in,yprev,y1,y2,result,x1,x2,x3");

        // Apply a constant input, then drain the pipeline.
        for (i = 0; i < 12; i = i + 1)
            drive_and_trace(5);

        for (i = 0; i < 10; i = i + 1)
            drive_and_trace(0);

        $finish;
    end

endmodule
