
`timescale 1ns/1ps

module systolic_array_registered #(
    parameter DATA_WIDTH = 8
)(
    input logic clk,
    input logic rst_n,

    input logic signed [DATA_WIDTH-1:0] x_in,
    input logic signed [DATA_WIDTH-1:0] y_prev,

    // Stationary weights supplied by the top-level
    input logic signed [DATA_WIDTH-1:0] w1,
    input logic signed [DATA_WIDTH-1:0] w2,
    input logic signed [DATA_WIDTH-1:0] w3,

    output logic signed [DATA_WIDTH-1:0] result
);

    // X connections
    logic signed [DATA_WIDTH-1:0] x_s3;
    logic signed [DATA_WIDTH-1:0] x_s2;
    logic signed [DATA_WIDTH-1:0] x_s1;

    // Y connections
    logic signed [DATA_WIDTH-1:0] y_s1;
    logic signed [DATA_WIDTH-1:0] y_s2;

    // Slice 3: First for X, last for Y
    systolic_slice_registered #(.DATA_WIDTH(DATA_WIDTH)) slice3 (
        .clk(clk),
        .rst_n(rst_n),
        .x_in(x_in),
        .w_in(w3),
        .y_in(y_s2),
        .x_out(x_s3),
        .y_out(result)
    );

    // Slice 2
    systolic_slice_registered #(.DATA_WIDTH(DATA_WIDTH)) slice2 (
        .clk(clk),
        .rst_n(rst_n),
        .x_in(x_s3),
        .w_in(w2),
        .y_in(y_s1),
        .x_out(x_s2),
        .y_out(y_s2)
    );

    // Slice 1: Last for X, first for Y
    systolic_slice_registered #(.DATA_WIDTH(DATA_WIDTH)) slice1 (
        .clk(clk),
        .rst_n(rst_n),
        .x_in(x_s2),
        .w_in(w1),
        .y_in(y_prev),
        .x_out(x_s1),
        .y_out(y_s1)
    );

endmodule
