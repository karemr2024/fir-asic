module mac #(
    parameter int W_S   = 8,
    parameter int W_H   = 8,
    parameter int N     = 4,
    parameter int ACC_W = W_S + W_H + $clog2(N)
) (
    input  logic                          clk,
    input  logic                          rst,
    input  logic                          clear,
    input  logic                          en,
    input  logic signed [W_S-1:0]         sample,
    input  logic signed [W_H-1:0]         coeff,
    output logic signed [W_S+W_H-1:0]     product,
    output logic signed [ACC_W-1:0]       acc
);

    localparam int ACC_W_MIN = W_S + W_H + $clog2(N);
    localparam int W_P = W_S + W_H;

    // Sign-extend the full product. A narrow ACC_W override is rejected below.
    logic signed [ACC_W-1:0] product_ext;

    multiplier #(
        .W_S(W_S),
        .W_H(W_H)
    ) u_multiplier (
        .a(sample),
        .b(coeff),
        .product(product)
    );

    assign product_ext = product;

    always_ff @(posedge clk) begin
        if (rst)
            acc <= '0;
        else if (clear)
            acc <= '0;
        else if (en)
            acc <= acc + product_ext;
    end

    initial begin
        if (N < 1)
            $fatal(1, "mac N must be >= 1, got %0d", N);
        if (W_P < 1)
            $fatal(1, "mac product width must be positive");
        if (ACC_W < ACC_W_MIN) begin
            $fatal(1,
                "ACC_W %0d is below W_S+W_H+$clog2(N)=%0d",
                ACC_W, ACC_W_MIN);
        end
    end

endmodule
