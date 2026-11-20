`timescale 1ns/1ps

module tb_coefficient_bank;

    logic clk = 0;
    logic rst = 1;
    logic coeff_we = 0;
    logic [1:0] coeff_addr = 0;
    logic signed [7:0] coeff_in = 0;
    logic [1:0] tap_idx = 0;
    wire signed [7:0] coeff_out;

    coefficient_bank dut (
        .clk(clk),
        .rst(rst),
        .coeff_we(coeff_we),
        .coeff_addr(coeff_addr),
        .coeff_in(coeff_in),
        .tap_idx(tap_idx),
        .coeff_out(coeff_out)
    );

    always #5 clk = ~clk;

    task automatic expect_tap(
        input logic [1:0] idx,
        input logic signed [7:0] expected
    );
        tap_idx = idx;
        #1;
        if (coeff_out !== expected) begin
            $fatal(1,
                "FAIL: coeff %0d expected %0d, got %0d",
                idx, expected, coeff_out);
        end
        $display("PASS: coeff %0d = %0d", idx, coeff_out);
    endtask

    task automatic expect_bank(
        input logic signed [7:0] exp0,
        input logic signed [7:0] exp1,
        input logic signed [7:0] exp2,
        input logic signed [7:0] exp3
    );
        // Reads are one nanosecond apart and do not wait for a clock.
        // A registered mux would fail this check.
        expect_tap(2'd0, exp0);
        expect_tap(2'd1, exp1);
        expect_tap(2'd2, exp2);
        expect_tap(2'd3, exp3);
    endtask

    task automatic write_coeff(
        input logic [1:0] addr,
        input logic signed [7:0] data,
        input logic signed [7:0] previous
    );
        @(negedge clk);
        rst = 0;
        coeff_we = 1;
        coeff_addr = addr;
        coeff_in = data;
        tap_idx = addr;
        #1;
        if (coeff_out !== previous) begin
            $fatal(1,
                "FAIL: coeff %0d changed before the clock: expected %0d, got %0d",
                addr, previous, coeff_out);
        end

        @(posedge clk);
        #1;
        coeff_we = 0;
        if (coeff_out !== data) begin
            $fatal(1,
                "FAIL: coeff %0d after write expected %0d, got %0d",
                addr, data, coeff_out);
        end
        $display("PASS: wrote coeff %0d = %0d", addr, coeff_out);
    endtask

    initial begin
        $dumpfile("coefficient_bank.vcd");
        $dumpvars(0, tb_coefficient_bank);

        coeff_we = 1;
        coeff_addr = 2'd2;
        coeff_in = -8'sd5;

        // Reset wins over coeff_we and discards the pending write.
        @(posedge clk);
        #1;
        coeff_we = 0;
        expect_bank(8'sd0, 8'sd0, 8'sd0, 8'sd0);
        $display("PASS: reset cleared coefficients");
        rst = 0;

        write_coeff(2'd0, 8'sd10, 8'sd0);
        expect_bank(8'sd10, 8'sd0, 8'sd0, 8'sd0);

        write_coeff(2'd1, -8'sd20, 8'sd0);
        expect_bank(8'sd10, -8'sd20, 8'sd0, 8'sd0);

        write_coeff(2'd2, 8'sd30, 8'sd0);
        expect_bank(8'sd10, -8'sd20, 8'sd30, 8'sd0);

        write_coeff(2'd3, -8'sd40, 8'sd0);
        expect_bank(8'sd10, -8'sd20, 8'sd30, -8'sd40);

        // Hold. A new input must not overwrite coeff 0.
        @(negedge clk);
        coeff_we = 0;
        coeff_addr = 2'd0;
        coeff_in = 8'sd127;
        @(posedge clk);
        #1;
        expect_bank(8'sd10, -8'sd20, 8'sd30, -8'sd40);
        $display("PASS: hold preserved coefficients");

        // Overwrite one entry. The other three stay put.
        write_coeff(2'd1, 8'sd127, -8'sd20);
        expect_bank(8'sd10, 8'sd127, 8'sd30, -8'sd40);

        // Signed extremes, including a second overwrite of coeff 0.
        write_coeff(2'd0, -8'sd128, 8'sd10);
        expect_bank(-8'sd128, 8'sd127, 8'sd30, -8'sd40);

        write_coeff(2'd3, -8'sd128, -8'sd40);
        expect_bank(-8'sd128, 8'sd127, 8'sd30, -8'sd128);

        // Reset again while a write is requested.
        @(negedge clk);
        rst = 1;
        coeff_we = 1;
        coeff_addr = 2'd1;
        coeff_in = 8'sd7;
        @(posedge clk);
        #1;
        coeff_we = 0;
        expect_bank(8'sd0, 8'sd0, 8'sd0, 8'sd0);
        $display("PASS: reset cleared a full bank");

        $display("ALL COEFFICIENT BANK TESTS PASSED");
        $finish;
    end

endmodule
