`timescale 1ns/1ps

// Connected controller and datapath. The expected sum is a software
// loop over the coefficients and samples this bench loaded.
module tb_fir_top_cfg #(
    parameter int N = 4,
    parameter int W_S = 8,
    parameter int W_H = 8,
    parameter int ACC_W = W_S + W_H + $clog2(N),
    localparam int ADDR_W = (N <= 1) ? 1 : $clog2(N)
);

    logic clk = 0;
    logic rst = 1;
    logic start = 0;
    wire busy;
    wire done;
    logic sample_en = 0;
    logic signed [W_S-1:0] sample_in = 0;
    logic coeff_we = 0;
    logic [ADDR_W-1:0] coeff_addr = 0;
    logic signed [W_H-1:0] coeff_in = 0;
    wire [ADDR_W-1:0] tap_idx;
    wire mac_clear;
    wire mac_en;
    wire signed [ACC_W-1:0] acc;

    int mac_ops;
    longint h [0:N-1];
    longint s_time [0:N-1];
    longint acc_seen;

    fir_top #(
        .N(N),
        .W_S(W_S),
        .W_H(W_H),
        .ACC_W(ACC_W)
    ) dut (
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

    localparam signed [W_S-1:0] S_MIN = {1'b1, {(W_S-1){1'b0}}};
    localparam signed [W_S-1:0] S_MAX = {1'b0, {(W_S-1){1'b1}}};
    localparam signed [W_H-1:0] H_MIN = {1'b1, {(W_H-1){1'b0}}};
    localparam signed [W_H-1:0] H_MAX = {1'b0, {(W_H-1){1'b1}}};

    function automatic longint ref_sum;
        longint sum;
        sum = 0;
        for (int j = 0; j < N; j++)
            sum += s_time[N - 1 - j] * h[j];
        return sum;
    endfunction

    task automatic expect_cycle(
        input logic exp_clear,
        input logic exp_en,
        input int exp_tap,
        input logic exp_busy,
        input logic exp_done,
        input longint exp_acc
    );
        @(posedge clk);
        #1;
        if (mac_clear !== exp_clear || mac_en !== exp_en || int'(tap_idx) !== exp_tap ||
            busy !== exp_busy || done !== exp_done || longint'(acc) !== exp_acc) begin
            $fatal(1,
                "FAIL N=%0d: expected clear=%0b en=%0b tap=%0d busy=%0b done=%0b acc=%0d, got clear=%0b en=%0b tap=%0d busy=%0b done=%0b acc=%0d",
                N, exp_clear, exp_en, exp_tap, exp_busy, exp_done, exp_acc,
                mac_clear, mac_en, int'(tap_idx), busy, done, longint'(acc));
        end
        if (int'(tap_idx) >= N)
            $fatal(1, "FAIL tap %0d is outside 0..%0d", int'(tap_idx), N - 1);
        if (exp_en)
            mac_ops += 1;
        if (exp_done && mac_ops != N)
            $fatal(1, "FAIL done after %0d MAC cycles, expected %0d", mac_ops, N);
    endtask

    task automatic write_coeff(input int addr, input logic signed [W_H-1:0] data);
        @(negedge clk);
        rst = 0;
        sample_en = 0;
        coeff_we = 1;
        coeff_addr = ADDR_W'(addr);
        coeff_in = data;
        @(posedge clk);
        #1;
        coeff_we = 0;
        h[addr] = longint'(data);
    endtask

    task automatic shift_sample(input logic signed [W_S-1:0] data);
        @(negedge clk);
        rst = 0;
        sample_en = 1;
        sample_in = data;
        coeff_we = 0;
        @(posedge clk);
        #1;
        sample_en = 0;
        for (int i = 0; i < N - 1; i++)
            s_time[i] = s_time[i + 1];
        s_time[N - 1] = longint'(data);
    endtask

    task automatic run_convolution;
        longint running;
        longint saved_acc;
        saved_acc = acc_seen;
        mac_ops = 0;
        @(negedge clk);
        start = 1;
        sample_en = 0;
        coeff_we = 0;
        sample_in = S_MAX;
        coeff_in = H_MAX;
        expect_cycle(1'b1, 1'b0, 0, 1'b1, 1'b0, saved_acc);
        @(negedge clk);
        start = 0;

        expect_cycle(1'b0, 1'b1, 0, 1'b1, 1'b0, 0);
        running = 0;
        for (int j = 0; j < N - 1; j++) begin
            running += s_time[N - 1 - j] * h[j];
            expect_cycle(1'b0, 1'b1, j + 1, 1'b1, 1'b0, running);
        end
        running += s_time[0] * h[N - 1];
        expect_cycle(1'b0, 1'b0, 0, 1'b1, 1'b1, running);
        expect_cycle(1'b0, 1'b0, 0, 1'b0, 1'b0, running);
        if (running !== ref_sum())
            $fatal(1, "FAIL running %0d, software %0d", running, ref_sum());
        acc_seen = running;
    endtask

    initial begin
        int j;

        $dumpfile("fir_top_cfg.vcd");
        $dumpvars(0, tb_fir_top_cfg);

        for (j = 0; j < N; j++) begin
            h[j] = 0;
            s_time[j] = 0;
        end
        acc_seen = 0;

        @(posedge clk);
        #1;
        if (acc !== '0 || busy !== 1'b0 || done !== 1'b0)
            $fatal(1, "FAIL reset acc=%0d busy=%0b done=%0b", longint'(acc), busy, done);
        $display("PASS reset N=%0d W_S=%0d W_H=%0d ACC_W=%0d", N, W_S, W_H, ACC_W);
        @(negedge clk);
        rst = 0;

        for (j = 0; j < N; j++) begin
            if (j % 2 == 0)
                write_coeff(j, W_H'(j + 1));
            else
                write_coeff(j, -W_H'(j + 1));
        end
        for (j = 0; j < N; j++) begin
            if (j % 2 == 0)
                shift_sample(W_S'(j + 1));
            else
                shift_sample(-W_S'(j + 1));
        end
        run_convolution();
        $display("PASS first convolution %0d", acc_seen);

        for (j = 0; j < N; j++) begin
            if (j % 2 == 0)
                write_coeff(j, -W_H'(j + 1));
            else
                write_coeff(j, W_H'(j + 1));
        end
        write_coeff(0, H_MIN);
        shift_sample(S_MIN);
        run_convolution();
        $display("PASS second convolution %0d", acc_seen);

        $display("ALL FIR TOP CFG TESTS PASSED (N=%0d W_S=%0d W_H=%0d ACC_W=%0d)",
            N, W_S, W_H, ACC_W);
        $finish;
    end

endmodule
