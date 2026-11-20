module fir_datapath #(
    parameter int N = 4,
    parameter int W_S = 8,
    parameter int W_H = 8,
    parameter int ACC_W = W_S + W_H + $clog2(N),
    localparam int ADDR_W = (N <= 1) ? 1 : $clog2(N),
    localparam int W_P = W_S + W_H
) (
    input  logic                       clk,
    input  logic                       rst,
    input  logic                       sample_en,
    input  logic signed [W_S-1:0]      sample_in,
    input  logic                       coeff_we,
    input  logic [ADDR_W-1:0]          coeff_addr,
    input  logic signed [W_H-1:0]      coeff_in,
    input  logic                       mac_clear,
    input  logic                       mac_en,
    input  logic [ADDR_W-1:0]          tap_idx,
    output logic signed [W_S-1:0]      sample_out,
    output logic signed [W_H-1:0]      coeff_out,
    output logic signed [W_P-1:0]      product,
    output logic signed [ACC_W-1:0]    acc
);

    // tap_idx is shared. There is no FSM here.
    sample_history #(
        .N(N),
        .W_S(W_S)
    ) u_sample_history (
        .clk(clk),
        .rst(rst),
        .sample_en(sample_en),
        .sample_in(sample_in),
        .tap_idx(tap_idx),
        .sample_out(sample_out)
    );

    coefficient_bank #(
        .N(N),
        .W_H(W_H)
    ) u_coefficient_bank (
        .clk(clk),
        .rst(rst),
        .coeff_we(coeff_we),
        .coeff_addr(coeff_addr),
        .coeff_in(coeff_in),
        .tap_idx(tap_idx),
        .coeff_out(coeff_out)
    );

    mac #(
        .W_S(W_S),
        .W_H(W_H),
        .N(N),
        .ACC_W(ACC_W)
    ) u_mac (
        .clk(clk),
        .rst(rst),
        .clear(mac_clear),
        .en(mac_en),
        .sample(sample_out),
        .coeff(coeff_out),
        .product(product),
        .acc(acc)
    );

endmodule
