`timescale 1ns/1ps

// Top-level bench for both RTL and gate-level runs of the synthesized
// configuration. Stimulus and the software reference are the ones in
// tb_fir_top_cfg.sv, with the parameters fixed at the synthesized values.
// Define GATE_LEVEL when the DUT is a netlist, which has no parameters.
module tb_fir_top_gate;

    localparam int N = 64;
    localparam int W_S = 16;
    localparam int W_H = 16;
    localparam int ACC_W = 40;
    localparam int ADDR_W = $clog2(N);

    // Matches PERIOD_NS in flow45/flow.env.
    localparam int CLK_PERIOD_NS = 20;
    // Outputs are sampled and inputs released this long after the rising
    // edge, clear of clock-tree insertion delay and clock-to-output delay.
    localparam int SETTLE_NS = CLK_PERIOD_NS / 4;
    // The full test takes about 330 cycles.
    localparam int WATCHDOG_CYCLES = 5000;
    // Prefix of every failure line, so the flow can match it without
    // picking up unrelated simulator text.
    localparam string FAIL_TAG = "FIRGATE FAIL";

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
    // Convolution number from 1, and the checked cycle within it from 0.
    int conv_idx = 0;
    int cycle_idx;
    longint h [0:N-1];
    longint s_time [0:N-1];
    longint acc_seen;

`ifdef GATE_LEVEL
    fir_top dut (
`else
    fir_top #(
        .N(N),
        .W_S(W_S),
        .W_H(W_H),
        .ACC_W(ACC_W)
    ) dut (
`endif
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

    always #(CLK_PERIOD_NS / 2) clk = ~clk;

    initial begin
        repeat (WATCHDOG_CYCLES) @(posedge clk);
        $display("FIRGATE TIMEOUT after %0d clock cycles", WATCHDOG_CYCLES);
        $fatal(1, "FIRGATE TIMEOUT");
    end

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
        #(SETTLE_NS);
        // The casts below map X and Z to 0, so check for unknowns first.
        if ($isunknown({mac_clear, mac_en, tap_idx, busy, done, acc}))
            $fatal(1, "%s unknown output conv=%0d cycle=%0d: clear=%b en=%b tap=%b busy=%b done=%b acc=%b",
                FAIL_TAG, conv_idx, cycle_idx, mac_clear, mac_en, tap_idx, busy, done, acc);
        if (mac_clear !== exp_clear || mac_en !== exp_en || int'(tap_idx) !== exp_tap ||
            busy !== exp_busy || done !== exp_done)
            $fatal(1,
                "%s control mismatch conv=%0d cycle=%0d: expected clear=%0b en=%0b tap=%0d busy=%0b done=%0b, got clear=%0b en=%0b tap=%0d busy=%0b done=%0b",
                FAIL_TAG, conv_idx, cycle_idx, exp_clear, exp_en, exp_tap, exp_busy, exp_done,
                mac_clear, mac_en, int'(tap_idx), busy, done);
        if (longint'(acc) !== exp_acc)
            $fatal(1, "%s acc mismatch conv=%0d cycle=%0d tap=%0d: expected %0d, got %0d",
                FAIL_TAG, conv_idx, cycle_idx, exp_tap, exp_acc, longint'(acc));
        if (int'(tap_idx) >= N)
            $fatal(1, "%s tap %0d is outside 0..%0d", FAIL_TAG, int'(tap_idx), N - 1);
        if (exp_en)
            mac_ops += 1;
        if (exp_done && mac_ops != N)
            $fatal(1, "%s done after %0d MAC cycles, expected %0d", FAIL_TAG, mac_ops, N);
        cycle_idx += 1;
    endtask

    task automatic write_coeff(input int addr, input logic signed [W_H-1:0] data);
        @(negedge clk);
        rst = 0;
        sample_en = 0;
        coeff_we = 1;
        coeff_addr = ADDR_W'(addr);
        coeff_in = data;
        @(posedge clk);
        #(SETTLE_NS);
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
        #(SETTLE_NS);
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
        conv_idx += 1;
        cycle_idx = 0;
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
            $fatal(1, "%s running %0d, software %0d", FAIL_TAG, running, ref_sum());
        acc_seen = running;
    endtask

    initial begin
        int j;

`ifdef DUMP_VCD
        $dumpfile("fir_top_gate.vcd");
        $dumpvars(0, tb_fir_top_gate);
`endif

        for (j = 0; j < N; j++) begin
            h[j] = 0;
            s_time[j] = 0;
        end
        acc_seen = 0;

        @(posedge clk);
        #(SETTLE_NS);
        if (acc !== '0 || busy !== 1'b0 || done !== 1'b0)
            $fatal(1, "%s reset acc=%b busy=%b done=%b", FAIL_TAG, acc, busy, done);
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

        $display("ALL FIR TOP GATE TESTS PASSED (N=%0d W_S=%0d W_H=%0d ACC_W=%0d)",
            N, W_S, W_H, ACC_W);
        $finish;
    end

endmodule
