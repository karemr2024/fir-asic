`timescale 1ns/1ps

module tb_mac;

    logic clk = 0;
    logic rst = 1;
    logic clear = 0;
    logic en = 0;
    // Default mac width is W_S + W_H + $clog2(N) = 18, not the old fixed 32.
    localparam int ACC_W = 8 + 8 + $clog2(4);

    logic signed [7:0] sample = 0;
    logic signed [7:0] coeff = 0;
    wire signed [15:0] product;
    wire signed [ACC_W-1:0] acc;

    mac dut (
        .clk(clk),
        .rst(rst),
        .clear(clear),
        .en(en),
        .sample(sample),
        .coeff(coeff),
        .product(product),
        .acc(acc)
    );

    always #5 clk = ~clk;

    task automatic check_cycle(
        input logic clear_i,
        input logic en_i,
        input logic signed [7:0] sample_i,
        input logic signed [7:0] coeff_i,
        input logic signed [15:0] exp_product,
        input logic signed [ACC_W-1:0] exp_acc
    );
        @(negedge clk);
        clear = clear_i;
        en = en_i;
        sample = sample_i;
        coeff = coeff_i;

        @(posedge clk);
        #1;

        if (product !== exp_product) begin
            $fatal(1,
                "FAIL: product %0d * %0d: expected %0d, got %0d",
                sample, coeff, exp_product, product);
        end

        if (acc !== exp_acc) begin
            $fatal(1,
                "FAIL: acc after %0d * %0d (clear=%0b en=%0b): expected %0d, got %0d",
                sample, coeff, clear, en, exp_acc, acc);
        end

        $display(
            "PASS: %0d * %0d = %0d, acc = %0d (clear=%0b en=%0b)",
            sample, coeff, product, acc, clear, en
        );
    endtask

    initial begin
        $dumpfile("mac.vcd");
        $dumpvars(0, tb_mac);

        // First rising edge is in reset.
        @(posedge clk);
        #1;
        if (acc !== 32'sd0) begin
            $fatal(1, "FAIL: reset acc expected 0, got %0d", acc);
        end
        $display("PASS: reset acc = 0");
        rst = 0;

        check_cycle(1'b0, 1'b1, 8'sd5, 8'sd3, 16'sd15, 32'sd15);
        check_cycle(1'b0, 1'b1, 8'sd5, -8'sd2, -16'sd10, 32'sd5);

        // Product follows the new operands. acc holds.
        check_cycle(1'b0, 1'b0, -8'sd4, -8'sd3, 16'sd12, 32'sd5);
        check_cycle(1'b0, 1'b1, -8'sd4, -8'sd3, 16'sd12, 32'sd17);

        // clear wins over en. The multiply still updates.
        check_cycle(1'b1, 1'b1, 8'sd6, 8'sd7, 16'sd42, 32'sd0);

        // 16384 + 16384 = 32768, which does not fit in signed 16 bits.
        check_cycle(1'b0, 1'b1, -8'sd128, -8'sd128, 16'sd16384, 32'sd16384);
        check_cycle(1'b0, 1'b1, -8'sd128, -8'sd128, 16'sd16384, 32'sd32768);
        check_cycle(1'b0, 1'b1, -8'sd128, 8'sd127, -16'sd16256, 32'sd16512);

        @(negedge clk);
        rst = 1;
        en = 1;
        clear = 0;
        sample = 8'sd9;
        coeff = 8'sd9;
        @(posedge clk);
        #1;
        if (product !== 16'sd81) begin
            $fatal(1, "FAIL: product during rst expected 81, got %0d", product);
        end
        if (acc !== 32'sd0) begin
            $fatal(1, "FAIL: rst during en expected acc 0, got %0d", acc);
        end
        $display("PASS: rst clears acc, product = %0d", product);

        $display("ALL MAC TESTS PASSED");
        $finish;
    end

endmodule
