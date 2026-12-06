`timescale 1ns/1ps

module latch_w1_window_tb;
    logic clk = 0;
    logic rst_n = 0;

    logic signed [7:0] x_in, y_prev;
    logic signed [7:0] w1, w2, w3;
    logic signed [7:0] result;

    integer cycle = 0;
    integer i;

    systolic_array_latch dut (
        .clk(clk),
        .rst_n(rst_n),
        .x_in(x_in),
        .y_prev(y_prev),
        .w1(w1), .w2(w2), .w3(w3),
        .result(result)
    );

    always #5 clk = ~clk;

    initial begin
        x_in = 0;
        y_prev = 0;
        w1 = 2;
        w2 = 3;
        w3 = 4;

        repeat (2) @(negedge clk);
        rst_n = 1;

        $display("cycle,x_in,x3,x2,x1,p1,p2,p3,y1,y2,y3");

        for (i = 0; i < 12; i = i + 1) begin
            @(negedge clk);
            case (i)
                0: x_in = 5;
                1: x_in = 6;
                2: x_in = 7;
                3: x_in = 8;
                4: x_in = -2;
                default: x_in = 0;
            endcase

            @(posedge clk);
            #1;
            cycle = cycle + 1;

            $display("%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d,%0d",
                cycle, x_in,
                dut.slice3.x_reg,
                dut.slice2.x_reg,
                dut.slice1.x_reg,
                dut.slice1.product_latch,
                dut.slice2.product_latch,
                dut.slice3.product_latch,
                dut.slice1.y_out,
                dut.slice2.y_out,
                result
            );
        end

        $finish;
    end
endmodule
