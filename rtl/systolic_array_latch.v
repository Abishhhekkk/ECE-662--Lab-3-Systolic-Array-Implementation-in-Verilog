`timescale 1ns/1ps

module systolic_array_latch #(
    parameter DATA_WIDTH = 8
)(
    input logic clk,
    input logic rst_n,

    input logic signed [DATA_WIDTH-1:0] x_in,
    input logic signed [DATA_WIDTH-1:0] y_prev,

    input logic signed [DATA_WIDTH-1:0] w1,
    input logic signed [DATA_WIDTH-1:0] w2,
    input logic signed [DATA_WIDTH-1:0] w3,

    output logic signed [DATA_WIDTH-1:0] result
);

    // X flows: Slice 3 -> Slice 2 -> Slice 1
    logic signed [DATA_WIDTH-1:0] x_s3;
    logic signed [DATA_WIDTH-1:0] x_s2;
    logic signed [DATA_WIDTH-1:0] x_unused;

    // Y flows: Slice 1 -> Slice 2 -> Slice 3
    logic signed [DATA_WIDTH-1:0] y_s1;
    logic signed [DATA_WIDTH-1:0] y_s2;

    // Slice 3
    systolic_slice_latch #(
        .DATA_WIDTH(DATA_WIDTH)
    ) slice3 (
        .clk(clk),
        .rst_n(rst_n),
        .x_in(x_in),
        .w_in(w3),
        .y_in(y_s2),
        .x_out(x_s3),
        .y_out(result)
    );

    // Slice 2
    systolic_slice_latch #(
        .DATA_WIDTH(DATA_WIDTH)
    ) slice2 (
        .clk(clk),
        .rst_n(rst_n),
        .x_in(x_s3),
        .w_in(w2),
        .y_in(y_s1),
        .x_out(x_s2),
        .y_out(y_s2)
    );

    // Slice 1
    systolic_slice_latch #(
        .DATA_WIDTH(DATA_WIDTH)
    ) slice1 (
        .clk(clk),
        .rst_n(rst_n),
        .x_in(x_s2),
        .w_in(w1),
        .y_in(y_prev),
        .x_out(x_unused),
        .y_out(y_s1)
    );

endmodule

