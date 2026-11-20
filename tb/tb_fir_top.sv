`timescale 1ns/1ps

module tb_fir_top;

    // Default accumulator width is 8+8+$clog2(4) = 18.
    localparam int ACC_W = 8 + 8 + $clog2(4);

    logic clk = 0;
    logic rst = 1;
    logic start = 0;
    wire busy;
    wire done;
    logic sample_en = 0;
    logic signed [7:0] sample_in = 0;
    logic coeff_we = 0;
    logic [1:0] coeff_addr = 0;
    logic signed [7:0] coeff_in = 0;
    wire [1:0] tap_idx;
    wire mac_clear;
    wire mac_en;
    wire signed [ACC_W-1:0] acc;

    int mac_ops;

    fir_top dut (
        .clk(clk),
        .rst(rst),
        .start(start),
        .busy(busy),
        .done(done),
        .sample_en(sample_en),
        .sample_in(sample_in),
        .coeff_we(coeff_we),
        .coeff_addr(coeff_addr),
        .coeff_in(coeff_in),
        .tap_idx(tap_idx),
        .mac_clear(mac_clear),
        .mac_en(mac_en),
        .acc(acc)
    );

    always #5 clk = ~clk;

    task automatic expect_cycle(
        input logic               exp_clear,
        input logic               exp_en,
        input logic [1:0]         exp_tap,
        input logic               exp_busy,
        input logic               exp_done,
        input logic signed [ACC_W-1:0] exp_acc
    );
        @(posedge clk);
        #1;
        if (mac_clear !== exp_clear || mac_en !== exp_en || tap_idx !== exp_tap ||
            busy !== exp_busy || done !== exp_done || acc !== exp_acc) begin
            $fatal(1,
                "FAIL: expected clear=%0b en=%0b tap=%0d busy=%0b done=%0b acc=%0d, got clear=%0b en=%0b tap=%0d busy=%0b done=%0b acc=%0d",
                exp_clear, exp_en, exp_tap, exp_busy, exp_done, exp_acc,
                mac_clear, mac_en, tap_idx, busy, done, acc);
        end
        if (exp_en)
            mac_ops += 1;
        if (exp_done && mac_ops !== 4) begin
            $fatal(1, "FAIL: done after %0d MAC cycles, expected 4", mac_ops);
        end
        $display(
            "PASS: clear=%0b en=%0b tap=%0d busy=%0b done=%0b acc=%0d",
            mac_clear, mac_en, tap_idx, busy, done, acc
        );
    endtask

    task automatic write_coeff(
        input logic [1:0] addr,
        input logic signed [7:0] data
    );
        @(negedge clk);
        sample_en = 0;
        coeff_we = 1;
        coeff_addr = addr;
        coeff_in = data;
        mac_ops = 0;
        @(posedge clk);
        #1;
        coeff_we = 0;
    endtask

    task automatic shift_sample(
        input logic signed [7:0] data
    );
        @(negedge clk);
        sample_en = 1;
        sample_in = data;
        coeff_we = 0;
        @(posedge clk);
        #1;
        sample_en = 0;
    endtask

    task automatic load_and_run(
        input logic signed [7:0] h0,
        input logic signed [7:0] h1,
        input logic signed [7:0] h2,
        input logic signed [7:0] h3,
        input logic signed [7:0] s0,
        input logic signed [7:0] s1,
        input logic signed [7:0] s2,
        input logic signed [7:0] s3,
        input logic signed [ACC_W-1:0] acc_before_clear,
        input logic signed [ACC_W-1:0] acc_tap0,
        input logic signed [ACC_W-1:0] acc_tap1,
        input logic signed [ACC_W-1:0] acc_tap2,
        input logic signed [ACC_W-1:0] acc_final
    );
        write_coeff(2'd0, h0);
        write_coeff(2'd1, h1);
        write_coeff(2'd2, h2);
        write_coeff(2'd3, h3);
        shift_sample(s0);
        shift_sample(s1);
        shift_sample(s2);
        shift_sample(s3);

        @(negedge clk);
        start = 1;
        sample_en = 0;
        sample_in = 8'sd99;
        coeff_we = 0;
        coeff_in = -8'sd7;
        mac_ops = 0;
        // Accepting edge enters CLEAR. acc has not been cleared yet.
        expect_cycle(1'b1, 1'b0, 2'd0, 1'b1, 1'b0, acc_before_clear);
        @(negedge clk);
        start = 0;

        // Clear has been sampled. Tap 0 is presented and not yet added.
        expect_cycle(1'b0, 1'b1, 2'd0, 1'b1, 1'b0, 32'sd0);
        expect_cycle(1'b0, 1'b1, 2'd1, 1'b1, 1'b0, acc_tap0);
        expect_cycle(1'b0, 1'b1, 2'd2, 1'b1, 1'b0, acc_tap1);
        expect_cycle(1'b0, 1'b1, 2'd3, 1'b1, 1'b0, acc_tap2);
        // done is still low while tap 3 is only being presented.
        expect_cycle(1'b0, 1'b0, 2'd0, 1'b1, 1'b1, acc_final);
        expect_cycle(1'b0, 1'b0, 2'd0, 1'b0, 1'b0, acc_final);
    endtask

    initial begin
        $dumpfile("fir_top.vcd");
        $dumpvars(0, tb_fir_top);

        @(posedge clk);
        #1;
        if (acc !== 32'sd0 || busy !== 1'b0 || done !== 1'b0) begin
            $fatal(1, "FAIL: reset acc=%0d busy=%0b done=%0b", acc, busy, done);
        end
        $display("PASS: reset acc=0");
        @(negedge clk);
        rst = 0;

        // h = [1, 2, 3, 4], s = [1, 2, 3, 4]
        // taps newest-first: samples 4,3,2,1 and coefficients 1,2,3,4
        // acc: 0, then 4, 10, 16, and 20 after tap 3.
        load_and_run(
            8'sd1, 8'sd2, 8'sd3, 8'sd4,
            8'sd1, 8'sd2, 8'sd3, 8'sd4,
            32'sd0, 32'sd4, 32'sd10, 32'sd16, 32'sd20
        );
        $display("PASS: first convolution acc=20");

        // h = [1, -1, 1, -1], s = [4, 3, 2, 1]
        // products 1, -2, 3, -4. A missed clear would finish at 18, not -2.
        load_and_run(
            8'sd1, -8'sd1, 8'sd1, -8'sd1,
            8'sd4, 8'sd3, 8'sd2, 8'sd1,
            32'sd20, 32'sd1, -32'sd1, 32'sd2, -32'sd2
        );
        $display("PASS: second convolution acc=-2");

        $display("ALL FIR TOP TESTS PASSED");
        $finish;
    end

endmodule
