`timescale 1ns/1ps

module tb_fir_controller;

    logic clk = 0;
    logic rst = 1;
    logic start = 0;
    wire [1:0] tap_idx;
    wire mac_clear;
    wire mac_en;
    wire busy;
    wire done;

    fir_controller dut (
        .clk(clk),
        .rst(rst),
        .start(start),
        .tap_idx(tap_idx),
        .mac_clear(mac_clear),
        .mac_en(mac_en),
        .busy(busy),
        .done(done)
    );

    always #5 clk = ~clk;

    task automatic expect_outputs(
        input logic       exp_clear,
        input logic       exp_en,
        input logic [1:0] exp_tap,
        input logic       exp_busy,
        input logic       exp_done
    );
        @(posedge clk);
        #1;
        if (mac_clear !== exp_clear || mac_en !== exp_en ||
            tap_idx !== exp_tap || busy !== exp_busy || done !== exp_done) begin
            $fatal(1,
                "FAIL: expected clear=%0b en=%0b tap=%0d busy=%0b done=%0b, got clear=%0b en=%0b tap=%0d busy=%0b done=%0b",
                exp_clear, exp_en, exp_tap, exp_busy, exp_done,
                mac_clear, mac_en, tap_idx, busy, done);
        end
        $display(
            "PASS: clear=%0b en=%0b tap=%0d busy=%0b done=%0b",
            mac_clear, mac_en, tap_idx, busy, done
        );
    endtask

    task automatic expect_convolution;
        expect_outputs(1'b0, 1'b1, 2'd0, 1'b1, 1'b0);
        expect_outputs(1'b0, 1'b1, 2'd1, 1'b1, 1'b0);
        expect_outputs(1'b0, 1'b1, 2'd2, 1'b1, 1'b0);
        expect_outputs(1'b0, 1'b1, 2'd3, 1'b1, 1'b0);
        expect_outputs(1'b0, 1'b0, 2'd0, 1'b1, 1'b1);
    endtask

    initial begin
        $dumpfile("fir_controller.vcd");
        $dumpvars(0, tb_fir_controller);

        start = 1;
        expect_outputs(1'b0, 1'b0, 2'd0, 1'b0, 1'b0);
        $display("PASS: reset held idle while start was high");

        @(negedge clk);
        rst = 0;
        start = 0;
        expect_outputs(1'b0, 1'b0, 2'd0, 1'b0, 1'b0);
        expect_outputs(1'b0, 1'b0, 2'd0, 1'b0, 1'b0);
        $display("PASS: stayed idle without start");

        // One accepted start. A second pulse during tap 1 must not restart.
        @(negedge clk);
        start = 1;
        expect_outputs(1'b1, 1'b0, 2'd0, 1'b1, 1'b0);
        @(negedge clk);
        start = 0;
        expect_outputs(1'b0, 1'b1, 2'd0, 1'b1, 1'b0);
        expect_outputs(1'b0, 1'b1, 2'd1, 1'b1, 1'b0);
        @(negedge clk);
        start = 1;
        expect_outputs(1'b0, 1'b1, 2'd2, 1'b1, 1'b0);
        @(negedge clk);
        start = 0;
        expect_outputs(1'b0, 1'b1, 2'd3, 1'b1, 1'b0);
        expect_outputs(1'b0, 1'b0, 2'd0, 1'b1, 1'b1);
        expect_outputs(1'b0, 1'b0, 2'd0, 1'b0, 1'b0);
        expect_outputs(1'b0, 1'b0, 2'd0, 1'b0, 1'b0);
        $display("PASS: start during MAC did not restart");

        // start stays high through CLEAR, MAC, and DONE.
        // The edge that leaves DONE is not idle, so the next cycle is idle
        // and only the edge after that starts again.
        @(negedge clk);
        start = 1;
        expect_outputs(1'b1, 1'b0, 2'd0, 1'b1, 1'b0);
        expect_convolution();
        expect_outputs(1'b0, 1'b0, 2'd0, 1'b0, 1'b0);
        $display("PASS: held start waited for an idle cycle");
        expect_outputs(1'b1, 1'b0, 2'd0, 1'b1, 1'b0);
        @(negedge clk);
        start = 0;
        expect_convolution();
        expect_outputs(1'b0, 1'b0, 2'd0, 1'b0, 1'b0);
        expect_outputs(1'b0, 1'b0, 2'd0, 1'b0, 1'b0);
        $display("PASS: second convolution completed once");

        // Synchronous reset in MAC wins over start.
        @(negedge clk);
        start = 1;
        expect_outputs(1'b1, 1'b0, 2'd0, 1'b1, 1'b0);
        @(negedge clk);
        start = 0;
        expect_outputs(1'b0, 1'b1, 2'd0, 1'b1, 1'b0);
        expect_outputs(1'b0, 1'b1, 2'd1, 1'b1, 1'b0);
        @(negedge clk);
        rst = 1;
        start = 1;
        expect_outputs(1'b0, 1'b0, 2'd0, 1'b0, 1'b0);
        @(negedge clk);
        rst = 0;
        start = 0;
        expect_outputs(1'b0, 1'b0, 2'd0, 1'b0, 1'b0);
        $display("PASS: reset during MAC returned to idle");

        $display("ALL FIR CONTROLLER TESTS PASSED");
        $finish;
    end

endmodule
