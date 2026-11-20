module fir_top (
    input  logic               clk,
    input  logic               rst,
    input  logic               start,
    output logic               busy,
    output logic               done,
    input  logic               sample_en,
    input  logic signed [7:0]  sample_in,
    input  logic               coeff_we,
    input  logic        [1:0]  coeff_addr,
    input  logic signed [7:0]  coeff_in,
    output logic [1:0]         tap_idx,
    output logic               mac_clear,
    output logic               mac_en,
    output logic signed [31:0] acc
);

    // Controller outputs connect straight to the datapath. Samples and
    // coefficients are still loaded from outside this module.
    // tap_idx, mac_clear, and mac_en are visible so the connection can be
    // checked. There is no output scaler.

    fir_controller u_controller (
        .clk(clk),
        .rst(rst),
        .start(start),
        .tap_idx(tap_idx),
        .mac_clear(mac_clear),
        .mac_en(mac_en),
        .busy(busy),
        .done(done)
    );

    fir_datapath u_datapath (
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
