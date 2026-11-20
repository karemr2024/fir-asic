`timescale 1ns/1ps

module tb_multiplier;

    logic signed [7:0] a;
    logic signed [7:0] b;
    wire  signed [15:0] product;

    multiplier dut (
        .a(a),
        .b(b),
        .product(product)
    );

    task automatic check_product(
        input logic signed [7:0] test_a,
        input logic signed [7:0] test_b,
        input logic signed [15:0] expected
    );

        a = test_a;
        b = test_b;

        // Allow combinational logic to settle
        #1;

        if (product !== expected) begin
            $fatal(1,
                "FAIL: %0d * %0d: expected %0d, got %0d",
                a, b, expected, product);
        end

        $display(
            "PASS: %0d * %0d = %0d",
            a, b, product
        );

    endtask

    initial begin

        $dumpfile("multiplier.vcd");
        $dumpvars(0, tb_multiplier);

        check_product(8'sd5,    8'sd3,    16'sd15);
        check_product(8'sd5,   -8'sd2,   -16'sd10);
        check_product(-8'sd4,  -8'sd3,    16'sd12);
        check_product(8'sd0,    8'sd127,  16'sd0);

        check_product(8'sd127,  8'sd127,  16'sd16129);

        check_product(-8'sd128, -8'sd128, 16'sd16384);

        check_product(-8'sd128, 8'sd127, -16'sd16256);

        $display("ALL MULTIPLIER TESTS PASSED");

        $finish;

    end

endmodule