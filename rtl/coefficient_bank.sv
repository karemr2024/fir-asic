module coefficient_bank (
    input  logic               clk,
    input  logic               rst,
    input  logic               coeff_we,
    input  logic        [1:0]  coeff_addr,
    input  logic signed [7:0]  coeff_in,
    input  logic        [1:0]  tap_idx,
    output logic signed [7:0]  coeff_out
);

    // Four 8-bit coefficients for the prototype. The proposed bank is
    // 64 coefficients of 16 bits, loaded from outside the chip.
    // coeff_addr is the write port. tap_idx is the combinational read port.
    logic signed [7:0] coeffs [0:3];

    always_ff @(posedge clk) begin
        if (rst) begin
            coeffs[0] <= 8'sd0;
            coeffs[1] <= 8'sd0;
            coeffs[2] <= 8'sd0;
            coeffs[3] <= 8'sd0;
        end else if (coeff_we) begin
            case (coeff_addr)
                2'd0: coeffs[0] <= coeff_in;
                2'd1: coeffs[1] <= coeff_in;
                2'd2: coeffs[2] <= coeff_in;
                2'd3: coeffs[3] <= coeff_in;
                default: ;
            endcase
        end
    end

    assign coeff_out = coeffs[tap_idx];

endmodule
