
`timescale 1ns/1ps

module systolic_slice_latch #(
    parameter DATA_WIDTH = 8
)(
    input logic clk,
    input logic rst_n,

    input logic signed [DATA_WIDTH-1:0] x_in,
    input logic signed [DATA_WIDTH-1:0] w_in,
    input logic signed [DATA_WIDTH-1:0] y_in,

    output logic signed [DATA_WIDTH-1:0] x_out,
    output logic signed [DATA_WIDTH-1:0] y_out
);

    // Stage 1: X flip-flop
    logic signed [DATA_WIDTH-1:0] x_reg;

    // Combinational multiplier
    logic signed [DATA_WIDTH-1:0] product_comb;

    // Stage 2: Product latch
    logic signed [DATA_WIDTH-1:0] product_latch;

    // Stage 3: Accumulation
    logic signed [DATA_WIDTH-1:0] accumulation_result;

    // Multiplication: retain lower DATA_WIDTH bits
    assign product_comb =
        $signed(x_reg) * $signed(w_in);

    // Accumulation: intentional DATA_WIDTH-bit truncation
    assign accumulation_result =
        y_in + product_latch;

    // X flip-flop
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            x_reg <= '0;
        else
            x_reg <= x_in;
    end

    // Active-low transparent latch:
    // Captures the multiplier output while clk is low.
    always_latch begin
        if (!rst_n)
            product_latch = '0;
        else if (!clk)
            product_latch = product_comb;
    end

    // Y output flip-flop
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            y_out <= '0;
        else
            y_out <= accumulation_result;
    end

    assign x_out = x_reg;

endmodule
