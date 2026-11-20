module sample_history #(
    parameter int N = 4,
    parameter int W_S = 8,
    localparam int ADDR_W = (N <= 1) ? 1 : $clog2(N)
) (
    input  logic                          clk,
    input  logic                          rst,
    input  logic                          sample_en,
    input  logic signed [W_S-1:0]         sample_in,
    input  logic [ADDR_W-1:0]             tap_idx,
    output logic signed [W_S-1:0]         sample_out
);

    // taps[0] is the newest sample.
    logic signed [W_S-1:0] taps [0:N-1];

    always_ff @(posedge clk) begin
        if (rst) begin
            for (int i = 0; i < N; i++)
                taps[i] <= '0;
        end else if (sample_en) begin
            taps[0] <= sample_in;
            for (int i = 1; i < N; i++)
                taps[i] <= taps[i-1];
        end
    end

    // An address wider than N-1 is possible when N is not a power of two.
    // Those codes are not storage locations.
    always_comb begin
        sample_out = '0;
        if (int'(tap_idx) < N)
            sample_out = taps[tap_idx];
    end

    initial begin
        if (N < 1)
            $fatal(1, "sample_history N must be >= 1, got %0d", N);
        if (W_S < 1)
            $fatal(1, "sample_history W_S must be >= 1, got %0d", W_S);
    end

endmodule
