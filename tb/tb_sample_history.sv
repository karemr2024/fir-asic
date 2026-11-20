`timescale 1ns/1ps

module tb_sample_history;

    logic clk = 0;
    logic rst = 1;
    logic sample_en = 0;
    logic signed [7:0] sample_in = 0;
    logic [1:0] tap_idx = 0;
    wire signed [7:0] sample_out;

    sample_history dut (
        .clk(clk),
        .rst(rst),
        .sample_en(sample_en),
        .sample_in(sample_in),
        .tap_idx(tap_idx),
        .sample_out(sample_out)
    );

    always #5 clk = ~clk;

    task automatic expect_tap(
        input logic [1:0] idx,
        input logic signed [7:0] expected
    );
        tap_idx = idx;
        #1;
        if (sample_out !== expected) begin
            $fatal(1,
                "FAIL: tap %0d expected %0d, got %0d",
                idx, expected, sample_out);
        end
        $display("PASS: tap %0d = %0d", idx, sample_out);
    endtask

    task automatic expect_history(
        input logic signed [7:0] exp0,
        input logic signed [7:0] exp1,
        input logic signed [7:0] exp2,
        input logic signed [7:0] exp3
    );
        // Tap reads are one nanosecond apart and do not wait for a clock.
        // A registered mux would fail this check.
        expect_tap(2'd0, exp0);
        expect_tap(2'd1, exp1);
        expect_tap(2'd2, exp2);
        expect_tap(2'd3, exp3);
    endtask

    task automatic shift_sample(
        input logic signed [7:0] next_sample
    );
        @(negedge clk);
        rst = 0;
        sample_en = 1;
        sample_in = next_sample;
        @(posedge clk);
        #1;
        sample_en = 0;
    endtask

    initial begin
        $dumpfile("sample_history.vcd");
        $dumpvars(0, tb_sample_history);

        sample_en = 1;
        sample_in = -8'sd5;

        // Reset wins over sample_en and discards the pending input.
        @(posedge clk);
        #1;
        sample_en = 0;
        expect_history(8'sd0, 8'sd0, 8'sd0, 8'sd0);
        $display("PASS: reset cleared history");
        rst = 0;

        shift_sample(8'sd10);
        expect_history(8'sd10, 8'sd0, 8'sd0, 8'sd0);

        shift_sample(-8'sd20);
        expect_history(-8'sd20, 8'sd10, 8'sd0, 8'sd0);

        shift_sample(8'sd30);
        expect_history(8'sd30, -8'sd20, 8'sd10, 8'sd0);

        shift_sample(-8'sd40);
        expect_history(-8'sd40, 8'sd30, -8'sd20, 8'sd10);

        // Hold. A new input must not enter, and the tap reads stay put.
        @(negedge clk);
        sample_en = 0;
        sample_in = 8'sd127;
        @(posedge clk);
        #1;
        expect_history(-8'sd40, 8'sd30, -8'sd20, 8'sd10);
        $display("PASS: hold preserved history");

        // The oldest sample, 10, drops off the end.
        shift_sample(-8'sd128);
        expect_history(-8'sd128, -8'sd40, 8'sd30, -8'sd20);

        // Reset again while a shift is requested.
        @(negedge clk);
        rst = 1;
        sample_en = 1;
        sample_in = 8'sd7;
        @(posedge clk);
        #1;
        sample_en = 0;
        expect_history(8'sd0, 8'sd0, 8'sd0, 8'sd0);
        $display("PASS: reset cleared a full history");

        $display("ALL SAMPLE HISTORY TESTS PASSED");
        $finish;
    end

endmodule
