
`timescale 1ns/1ps

module systolic_slice_registered #(
    parameter DATA_WIDTH = 8
)(
    input  logic clk,
    input  logic rst_n,

    input  logic signed [DATA_WIDTH-1:0] x_in,
    input  logic signed [DATA_WIDTH-1:0] w_in,
    input  logic signed [DATA_WIDTH-1:0] y_in,

    output logic signed [DATA_WIDTH-1:0] x_out,
    output logic signed [DATA_WIDTH-1:0] y_out
);

    // Stage 1: Input feature pipeline
    logic signed [DATA_WIDTH-1:0] x_reg;

    // Stage 2: Multiplier pipeline
    logic signed [(2*DATA_WIDTH)-1:0] product_reg;

    // Sign-extended operands
    logic signed [(2*DATA_WIDTH)-1:0] x_extended;
    logic signed [(2*DATA_WIDTH)-1:0] w_extended;
    logic signed [(2*DATA_WIDTH)-1:0] y_extended;

    // Stage 3: Accumulation
    logic signed [(2*DATA_WIDTH)-1:0] accumulation_sum;
    logic signed [DATA_WIDTH-1:0] y_reg;

    // Explicit sign extension
    assign x_extended = {
        {DATA_WIDTH{x_reg[DATA_WIDTH-1]}}, x_reg
    };

    assign w_extended = {
        {DATA_WIDTH{w_in[DATA_WIDTH-1]}}, w_in
    };

    assign y_extended = {
        {DATA_WIDTH{y_in[DATA_WIDTH-1]}}, y_in
    };

    // Full-width signed multiplication and accumulation
    assign accumulation_sum = y_extended + product_reg;

    // Sequential pipeline
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            x_reg       <= '0;
            product_reg <= '0;
            y_reg       <= '0;
        end
        else begin
            x_reg       <= x_in;
            product_reg <= x_extended * w_extended;

            // Intentional truncation to DATA_WIDTH bits
            y_reg <= accumulation_sum[DATA_WIDTH-1:0];
        end
    end

    assign x_out = x_reg;
    assign y_out = y_reg;

endmodule
