`timescale 1ns/1ps

module tb_fir_datapath;

    // Default accumulator width is 8+8+$clog2(4) = 18.
    localparam int ACC_W = 8 + 8 + $clog2(4);

    logic clk = 0;
    logic rst = 1;
    logic sample_en = 0;
    logic signed [7:0] sample_in = 0;
    logic coeff_we = 0;
    logic [1:0] coeff_addr = 0;
    logic signed [7:0] coeff_in = 0;
    logic mac_clear = 0;
    logic mac_en = 0;
    logic [1:0] tap_idx = 0;
    wire signed [7:0] sample_out;
    wire signed [7:0] coeff_out;
    wire signed [15:0] product;
    wire signed [ACC_W-1:0] acc;

    fir_datapath dut (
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
        .sample_out(sample_out),
        .coeff_out(coeff_out),
        .product(product),
        .acc(acc)
    );

    always #5 clk = ~clk;

    task automatic expect_pair(
        input logic [1:0] idx,
        input logic signed [7:0] exp_sample,
        input logic signed [7:0] exp_coeff
    );
        tap_idx = idx;
        #1;
        if (sample_out !== exp_sample || coeff_out !== exp_coeff) begin
            $fatal(1,
                "FAIL: tap %0d expected sample %0d coeff %0d, got sample %0d coeff %0d",
                idx, exp_sample, exp_coeff, sample_out, coeff_out);
        end
        $display("PASS: tap %0d sample %0d coeff %0d", idx, sample_out, coeff_out);
    endtask

    task automatic expect_storage(
        input logic signed [7:0] s0,
        input logic signed [7:0] s1,
        input logic signed [7:0] s2,
        input logic signed [7:0] s3,
        input logic signed [7:0] h0,
        input logic signed [7:0] h1,
        input logic signed [7:0] h2,
        input logic signed [7:0] h3
    );
        // Reads do not wait for a clock. A registered tap mux would fail.
        expect_pair(2'd0, s0, h0);
        expect_pair(2'd1, s1, h1);
        expect_pair(2'd2, s2, h2);
        expect_pair(2'd3, s3, h3);
    endtask

    task automatic write_coeff(
        input logic [1:0] addr,
        input logic signed [7:0] data
    );
        @(negedge clk);
        rst = 0;
        sample_en = 0;
        coeff_we = 1;
        coeff_addr = addr;
        coeff_in = data;
        mac_clear = 0;
        mac_en = 0;
        @(posedge clk);
        #1;
        coeff_we = 0;
        $display("PASS: wrote h[%0d] = %0d", addr, data);
    endtask

    task automatic shift_sample(
        input logic signed [7:0] data,
        input logic signed [7:0] exp_newest
    );
        @(negedge clk);
        rst = 0;
        sample_en = 1;
        sample_in = data;
        coeff_we = 0;
        mac_clear = 0;
        mac_en = 0;
        @(posedge clk);
        #1;
        sample_en = 0;
        tap_idx = 2'd0;
        #1;
        if (sample_out !== exp_newest) begin
            $fatal(1,
                "FAIL: newest sample expected %0d, got %0d",
                exp_newest, sample_out);
        end
        $display("PASS: shifted sample %0d", sample_out);
    endtask

    task automatic clear_acc(
        input logic signed [ACC_W-1:0] exp_acc_before
    );
        @(negedge clk);
        rst = 0;
        sample_en = 0;
        sample_in = 8'sd99;
        coeff_we = 0;
        coeff_addr = 2'd0;
        coeff_in = -8'sd7;
        mac_clear = 1;
        mac_en = 1;
        tap_idx = 2'd0;
        @(posedge clk);
        #1;
        mac_clear = 0;
        mac_en = 0;
        if (acc !== 32'sd0) begin
            $fatal(1,
                "FAIL: clear expected acc 0, got %0d (was %0d, mac_en was 1)",
                acc, exp_acc_before);
        end
        $display("PASS: clear set acc to 0 (was %0d)", exp_acc_before);
    endtask

    task automatic mac_tap(
        input logic [1:0] idx,
        input logic signed [7:0] exp_sample,
        input logic signed [7:0] exp_coeff,
        input logic signed [15:0] exp_product,
        input logic signed [ACC_W-1:0] exp_acc
    );
        @(negedge clk);
        rst = 0;
        sample_en = 0;
        sample_in = 8'sd99;
        coeff_we = 0;
        coeff_in = -8'sd7;
        mac_clear = 0;
        mac_en = 1;
        tap_idx = idx;
        #1;
        if (sample_out !== exp_sample || coeff_out !== exp_coeff) begin
            $fatal(1,
                "FAIL: tap %0d expected sample %0d coeff %0d, got sample %0d coeff %0d",
                idx, exp_sample, exp_coeff, sample_out, coeff_out);
        end
        if (product !== exp_product) begin
            $fatal(1,
                "FAIL: tap %0d product expected %0d, got %0d",
                idx, exp_product, product);
        end

        @(posedge clk);
        #1;
        mac_en = 0;
        if (acc !== exp_acc || product !== exp_product) begin
            $fatal(1,
                "FAIL: tap %0d expected product %0d acc %0d, got product %0d acc %0d",
                idx, exp_product, exp_acc, product, acc);
        end
        $display(
            "PASS: tap %0d  %0d * %0d = %0d, acc = %0d",
            idx, sample_out, coeff_out, product, acc
        );
    endtask

    initial begin
        $dumpfile("fir_datapath.vcd");
        $dumpvars(0, tb_fir_datapath);

        sample_en = 1;
        sample_in = -8'sd5;
        coeff_we = 1;
        coeff_addr = 2'd1;
        coeff_in = 8'sd9;
        mac_en = 1;
        mac_clear = 0;

        @(posedge clk);
        #1;
        sample_en = 0;
        coeff_we = 0;
        mac_en = 0;
        if (acc !== 32'sd0) begin
            $fatal(1, "FAIL: reset acc expected 0, got %0d", acc);
        end
        expect_storage(8'sd0, 8'sd0, 8'sd0, 8'sd0, 8'sd0, 8'sd0, 8'sd0, 8'sd0);
        $display("PASS: reset cleared datapath");
        rst = 0;

        // h[j] is stored at address j.
        write_coeff(2'd0, 8'sd1);
        write_coeff(2'd1, 8'sd2);
        write_coeff(2'd2, 8'sd3);
        write_coeff(2'd3, 8'sd4);
        expect_storage(8'sd0, 8'sd0, 8'sd0, 8'sd0, 8'sd1, 8'sd2, 8'sd3, 8'sd4);

        // Time order s[0]..s[3]. Tap 0 becomes the newest sample.
        shift_sample(8'sd1, 8'sd1);
        shift_sample(8'sd2, 8'sd2);
        shift_sample(8'sd3, 8'sd3);
        shift_sample(8'sd4, 8'sd4);
        expect_storage(8'sd4, 8'sd3, 8'sd2, 8'sd1, 8'sd1, 8'sd2, 8'sd3, 8'sd4);

        // clear wins over mac_en. Storage must hold.
        clear_acc(32'sd0);
        expect_storage(8'sd4, 8'sd3, 8'sd2, 8'sd1, 8'sd1, 8'sd2, 8'sd3, 8'sd4);

        // o[3] = 4*1 + 3*2 + 2*3 + 1*4 = 20.
        mac_tap(2'd0, 8'sd4, 8'sd1, 16'sd4,  32'sd4);
        mac_tap(2'd1, 8'sd3, 8'sd2, 16'sd6,  32'sd10);
        mac_tap(2'd2, 8'sd2, 8'sd3, 16'sd6,  32'sd16);
        mac_tap(2'd3, 8'sd1, 8'sd4, 16'sd4,  32'sd20);

        // sample_en and coeff_we stayed low through the dot product.
        expect_storage(8'sd4, 8'sd3, 8'sd2, 8'sd1, 8'sd1, 8'sd2, 8'sd3, 8'sd4);
        $display("PASS: storage held during MAC");

        clear_acc(32'sd20);
        expect_storage(8'sd4, 8'sd3, 8'sd2, 8'sd1, 8'sd1, 8'sd2, 8'sd3, 8'sd4);

        $display("ALL FIR DATAPATH TESTS PASSED");
        $finish;
    end

endmodule
