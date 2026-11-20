module fir_datapath (
    input  logic               clk,
    input  logic               rst,
    input  logic               sample_en,
    input  logic signed [7:0]  sample_in,
    input  logic               coeff_we,
    input  logic        [1:0]  coeff_addr,
    input  logic signed [7:0]  coeff_in,
    input  logic               mac_clear,
    input  logic               mac_en,
    input  logic        [1:0]  tap_idx,
    output logic signed [7:0]  sample_out,
    output logic signed [7:0]  coeff_out,
    output logic signed [15:0] product,
    output logic signed [31:0] acc
);

    // Manual 4-tap datapath. tap_idx is shared. There is no FSM here.
    // The proposed accelerator adds a controller and widens this to 64 taps.

    sample_history u_sample_history (
        .clk(clk),
        .rst(rst),
        .sample_en(sample_en),
        .sample_in(sample_in),
        .tap_idx(tap_idx),
        .sample_out(sample_out)
    );

    coefficient_bank u_coefficient_bank (
        .clk(clk),
        .rst(rst),
        .coeff_we(coeff_we),
        .coeff_addr(coeff_addr),
        .coeff_in(coeff_in),
        .tap_idx(tap_idx),
        .coeff_out(coeff_out)
    );

    mac u_mac (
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
