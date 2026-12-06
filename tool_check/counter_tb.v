`timescale 1ns/1ps
// Self-checking testbench for counter.v (plain Verilog)
module counter_tb;
    reg        clk;
    reg        rst_n;
    reg        en;
    wire [7:0] count;
    integer    errors;

    counter dut (.clk(clk), .rst_n(rst_n), .en(en), .count(count));

    initial clk = 0;
    always #5 clk = ~clk;                    // 10 ns clock period

    task check(input [7:0] expected);
        begin
            if (count !== expected) begin
                errors = errors + 1;
                $display("ERROR at %0t ns: count=%0d, expected %0d", $time, count, expected);
            end
        end
    endtask

    initial begin
        errors = 0; rst_n = 0; en = 0;
        $dumpfile("counter.vcd");            // waveform output file
        $dumpvars(0, counter_tb);            // record every signal
        #12 rst_n = 1;                       // release reset
        en = 1;
        repeat (10) @(posedge clk);
        #1 check(8'd10);                     // counted 10 times
        en = 0;
        repeat (3) @(posedge clk);
        #1 check(8'd10);                     // holds while disabled
        en = 1;
        repeat (246) @(posedge clk);         // 10 + 246 = 256 -> wraps to 0
        #1 check(8'd0);
        #1 rst_n = 0;
        #1 check(8'd0);                      // asynchronous reset
        if (errors == 0) $display("PASS: all checks passed");
        else             $display("FAIL: %0d error(s)", errors);
        $finish;
    end
endmodule