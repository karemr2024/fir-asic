module fir_top #(
    parameter int N = 4,
    parameter int W_S = 8,
    parameter int W_H = 8,
    parameter int ACC_W = W_S + W_H + $clog2(N),
    localparam int ADDR_W = (N <= 1) ? 1 : $clog2(N)
) (
    input  logic                       clk,
    input  logic                       rst,
    input  logic                       start,
    output logic                       busy,
    output logic                       done,
    input  logic                       sample_en,
    input  logic signed [W_S-1:0]      sample_in,
    input  logic                       coeff_we,
    input  logic [ADDR_W-1:0]          coeff_addr,
    input  logic signed [W_H-1:0]      coeff_in,
    output logic [ADDR_W-1:0]          tap_idx,
    output logic                       mac_clear,
    output logic                       mac_en,
    output logic signed [ACC_W-1:0]    acc
);

    // Controller outputs connect straight to the datapath. Samples and
    // coefficients are still loaded from outside this module.
    // tap_idx, mac_clear, and mac_en are visible so the connection can be
    // checked. There is no output scaler.

    fir_controller #(
        .N(N)
    ) u_controller (
        .clk(clk),
        .rst(rst),
        .start(start),
        .tap_idx(tap_idx),
        .mac_clear(mac_clear),
        .mac_en(mac_en),
        .busy(busy),
        .done(done)
    );

    fir_datapath #(
        .N(N),
        .W_S(W_S),
        .W_H(W_H),
        .ACC_W(ACC_W)
    ) u_datapath (
        .clk(clk),
        .rst(rst),
        .sample_en(sample_en),
        .sample_in(sample_in),
        .coeff_we(coeff_we),
        .coeff_addr(coeff_addr),
        .coeff_in(coeff_in),
        .mac_clear(mac_clear),
        .mac_en(mac_en),
        .tap_idx(tap_idx),
        .sample_out(),
        .coeff_out(),
        .product(),
        .acc(acc)
    );

endmodule
