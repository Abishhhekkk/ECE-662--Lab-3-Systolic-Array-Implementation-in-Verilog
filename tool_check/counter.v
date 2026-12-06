// 8-bit up-counter with enable and active-low asynchronous reset.
// A tool-check example only. It is unrelated to Lab 3.
module counter (
    input  wire       clk,
    input  wire       rst_n,   // active-low reset
    input  wire       en,      // count only when high
    output reg  [7:0] count
);
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)      count <= 8'd0;
        else if (en)     count <= count + 8'd1;
    end
endmodule