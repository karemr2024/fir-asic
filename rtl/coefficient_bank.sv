module coefficient_bank #(
    parameter int N = 4,
    parameter int W_H = 8,
    localparam int ADDR_W = (N <= 1) ? 1 : $clog2(N)
) (
    input  logic                          clk,
    input  logic                          rst,
    input  logic                          coeff_we,
    input  logic [ADDR_W-1:0]             coeff_addr,
    input  logic signed [W_H-1:0]         coeff_in,
    input  logic [ADDR_W-1:0]             tap_idx,
    output logic signed [W_H-1:0]         coeff_out
);

    // coeff_addr is the write port. tap_idx is the combinational read port.
    logic signed [W_H-1:0] coeffs [0:N-1];

    always_ff @(posedge clk) begin
        if (rst) begin
            for (int i = 0; i < N; i++)
                coeffs[i] <= '0;
        end else if (coeff_we && int'(coeff_addr) < N) begin
            coeffs[coeff_addr] <= coeff_in;
        end
    end

    // Codes at or above N exist when N is not a power of two. They are not entries.
    always_comb begin
        coeff_out = '0;
        if (int'(tap_idx) < N)
            coeff_out = coeffs[tap_idx];
    end

    initial begin
        if (N < 1)
            $fatal(1, "coefficient_bank N must be >= 1, got %0d", N);
        if (W_H < 1)
            $fatal(1, "coefficient_bank W_H must be >= 1, got %0d", W_H);
    end

endmodule
