module mac (
    input  logic               clk,
    input  logic               rst,
    input  logic               clear,
    input  logic               en,
    input  logic signed [7:0]  sample,
    input  logic signed [7:0]  coeff,
    output logic signed [15:0] product,
    output logic signed [31:0] acc
);

    // Two full-scale 8x8 products are 32768, which does not fit in signed
    // 16 bits. A 32-bit sum holds 64 such products (64 * 16384 = 1048576).
    logic signed [31:0] product_ext;

    multiplier u_multiplier (
        .a(sample),
        .b(coeff),
        .product(product)
    );

    assign product_ext = product;

    always_ff @(posedge clk) begin
        if (rst)
            acc <= 32'sd0;
        else if (clear)
            acc <= 32'sd0;
        else if (en)
            acc <= acc + product_ext;
    end

endmodule
