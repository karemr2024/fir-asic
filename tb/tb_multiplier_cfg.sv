`timescale 1ns/1ps

// Width configuration for multiplier. Defaults match the 8-bit prototype.
// A wrapper or -s top selects other W_S and W_H at elaboration.
module tb_multiplier_cfg #(
    parameter int W_S = 8,
    parameter int W_H = 8
);

    localparam int W_P = W_S + W_H;

    logic signed [W_S-1:0] a;
    logic signed [W_H-1:0] b;
    wire  signed [W_P-1:0] product;

    multiplier #(
        .W_S(W_S),
        .W_H(W_H)
    ) dut (
        .a(a),
        .b(b),
        .product(product)
    );

    localparam signed [W_S-1:0] S_MIN = {1'b1, {(W_S-1){1'b0}}};
    localparam signed [W_S-1:0] S_MAX = {1'b0, {(W_S-1){1'b1}}};
    localparam signed [W_H-1:0] H_MIN = {1'b1, {(W_H-1){1'b0}}};
    localparam signed [W_H-1:0] H_MAX = {1'b0, {(W_H-1){1'b1}}};

    function automatic longint ref_product(
        input logic signed [W_S-1:0] x,
        input logic signed [W_H-1:0] y
    );
        ref_product = longint'(x) * longint'(y);
    endfunction

    task automatic check(
        input logic signed [W_S-1:0] test_a,
        input logic signed [W_H-1:0] test_b
    );
        longint expected;

        a = test_a;
        b = test_b;
        expected = ref_product(test_a, test_b);
        #1;

        if (longint'(product) !== expected) begin
            $fatal(1,
                "FAIL W_S=%0d W_H=%0d: %0d * %0d expected %0d, got %0d",
                W_S, W_H, longint'(test_a), longint'(test_b),
                expected, longint'(product));
        end
        $display("PASS W_S=%0d W_H=%0d: %0d * %0d = %0d",
            W_S, W_H, longint'(test_a), longint'(test_b), longint'(product));
    endtask

    initial begin
        $dumpfile("multiplier_cfg.vcd");
        $dumpvars(0, tb_multiplier_cfg);

        check(W_S'(5), W_H'(3));
        check(W_S'(5), -W_H'(2));
        check(-W_S'(4), -W_H'(3));
        check(W_S'(0), H_MAX);
        check(S_MAX, H_MAX);
        check(S_MIN, H_MIN);
        check(S_MIN, H_MAX);
        check(S_MAX, H_MIN);

        $display("ALL MULTIPLIER CFG TESTS PASSED (W_S=%0d W_H=%0d)", W_S, W_H);
        $finish;
    end

endmodule
