`timescale 1ns/1ps

// One controller depth. The expected tap order is 0 .. N-1, then done.
module tb_fir_controller_cfg #(
    parameter int N = 4,
    localparam int ADDR_W = (N <= 1) ? 1 : $clog2(N)
);

    logic clk = 0;
    logic rst = 1;
    logic start = 0;
    wire [ADDR_W-1:0] tap_idx;
    wire mac_clear;
    wire mac_en;
    wire busy;
    wire done;

    int mac_ops;

    fir_controller #(
        .N(N)
    ) dut (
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
        input logic exp_clear,
        input logic exp_en,
        input int exp_tap,
        input logic exp_busy,
        input logic exp_done
    );
        @(posedge clk);
        #1;
        if (mac_clear !== exp_clear || mac_en !== exp_en ||
            int'(tap_idx) !== exp_tap || busy !== exp_busy || done !== exp_done) begin
            $fatal(1,
                "FAIL N=%0d: expected clear=%0b en=%0b tap=%0d busy=%0b done=%0b, got clear=%0b en=%0b tap=%0d busy=%0b done=%0b",
                N, exp_clear, exp_en, exp_tap, exp_busy, exp_done,
                mac_clear, mac_en, int'(tap_idx), busy, done);
        end
        if (mac_en)
            mac_ops += 1;
        if (int'(tap_idx) >= N)
            $fatal(1, "FAIL tap %0d is outside 0..%0d", int'(tap_idx), N - 1);
    endtask

    task automatic expect_convolution;
        int i;
        mac_ops = 0;
        for (i = 0; i < N; i++)
            expect_outputs(1'b0, 1'b1, i, 1'b1, 1'b0);
        expect_outputs(1'b0, 1'b0, 0, 1'b1, 1'b1);
        if (mac_ops != N)
            $fatal(1, "FAIL mac cycles %0d, expected %0d", mac_ops, N);
    endtask

    initial begin
        $dumpfile("fir_controller_cfg.vcd");
        $dumpvars(0, tb_fir_controller_cfg);

        start = 1;
        expect_outputs(1'b0, 1'b0, 0, 1'b0, 1'b0);
        $display("PASS reset held idle while start was high");

        @(negedge clk);
        rst = 0;
        start = 0;
        expect_outputs(1'b0, 1'b0, 0, 1'b0, 1'b0);
        $display("PASS stayed idle without start");

        @(negedge clk);
        start = 1;
        expect_outputs(1'b1, 1'b0, 0, 1'b1, 1'b0);
        @(negedge clk);
        start = 0;
        expect_outputs(1'b0, 1'b1, 0, 1'b1, 1'b0);
        expect_outputs(1'b0, 1'b1, 1, 1'b1, 1'b0);
        @(negedge clk);
        start = 1;
        expect_outputs(1'b0, 1'b1, 2, 1'b1, 1'b0);
        @(negedge clk);
        start = 0;
        for (int i = 3; i < N; i++)
            expect_outputs(1'b0, 1'b1, i, 1'b1, 1'b0);
        expect_outputs(1'b0, 1'b0, 0, 1'b1, 1'b1);
        expect_outputs(1'b0, 1'b0, 0, 1'b0, 1'b0);
        $display("PASS start during MAC did not restart");

        @(negedge clk);
        start = 1;
        expect_outputs(1'b1, 1'b0, 0, 1'b1, 1'b0);
        expect_convolution();
        expect_outputs(1'b0, 1'b0, 0, 1'b0, 1'b0);
        $display("PASS held start waited for an idle cycle");
        expect_outputs(1'b1, 1'b0, 0, 1'b1, 1'b0);
        @(negedge clk);
        start = 0;
        expect_convolution();
        expect_outputs(1'b0, 1'b0, 0, 1'b0, 1'b0);
        $display("PASS second convolution completed once");

        @(negedge clk);
        start = 1;
        expect_outputs(1'b1, 1'b0, 0, 1'b1, 1'b0);
        @(negedge clk);
        start = 0;
        expect_outputs(1'b0, 1'b1, 0, 1'b1, 1'b0);
        @(negedge clk);
        rst = 1;
        start = 1;
        expect_outputs(1'b0, 1'b0, 0, 1'b0, 1'b0);
        @(negedge clk);
        rst = 0;
        start = 0;
        expect_outputs(1'b0, 1'b0, 0, 1'b0, 1'b0);
        $display("PASS reset during MAC returned to idle");

        $display("ALL FIR CONTROLLER CFG TESTS PASSED (N=%0d ADDR_W=%0d)", N, ADDR_W);
        $finish;
    end

endmodule
