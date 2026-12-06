
`timescale 1ns/1ps

module systolic_slice_aligned #(
    parameter DATA_WIDTH = 8,
    parameter PRODUCT_DELAY = 0
)(
    input logic clk,
    input logic rst_n,

    input logic signed [DATA_WIDTH-1:0] x_in,
    input logic signed [DATA_WIDTH-1:0] w_in,
    input logic signed [DATA_WIDTH-1:0] y_in,

    output logic signed [DATA_WIDTH-1:0] x_out,
    output logic signed [DATA_WIDTH-1:0] y_out
);

    localparam PRODUCT_WIDTH = 2 * DATA_WIDTH;

    // Input feature register
    logic signed [DATA_WIDTH-1:0] x_reg;

    // Product pipeline
    logic signed [PRODUCT_WIDTH-1:0]
        product_pipe [0:PRODUCT_DELAY];

    // Multiplier output
    logic signed [PRODUCT_WIDTH-1:0] product;

    // Sign-extended accumulator input
    logic signed [PRODUCT_WIDTH-1:0] y_extended;

    // Explicit DATA_WIDTH-bit accumulation result
    logic signed [DATA_WIDTH-1:0] accumulation_result;

    // Signed multiplication
    assign product = $signed(x_reg) * $signed(w_in);

    // Sign extension
    assign y_extended = {
        {DATA_WIDTH{y_in[DATA_WIDTH-1]}}, y_in
    };

    // Accumulation with intentional truncation
    assign accumulation_result =
    DATA_WIDTH'(y_extended + product_pipe[PRODUCT_DELAY]);

    integer i;

    // Sequential pipeline
    always_ff @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            x_reg <= '0;
            y_out <= '0;

            for (i = 0; i <= PRODUCT_DELAY; i = i + 1)
                product_pipe[i] <= '0;
        end
        else begin
            x_reg <= x_in;

            product_pipe[0] <= product;

            for (i = 1; i <= PRODUCT_DELAY; i = i + 1)
                product_pipe[i] <= product_pipe[i-1];

            y_out <= accumulation_result;
        end
    end

    assign x_out = x_reg;

endmodule
