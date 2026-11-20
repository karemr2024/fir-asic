module multiplier #(
    parameter int W_S = 8,
    parameter int W_H = 8
) (
    input  logic signed [W_S-1:0]       a,
    input  logic signed [W_H-1:0]       b,
    output logic signed [W_S+W_H-1:0]   product
);

    // Full signed product. W_S + W_H holds both same-sign extremes.
    assign product = a * b;

endmodule
