`timescale 1ns/1ps

// One MAC configuration. N sets the default accumulator width.
module tb_mac_cfg #(
    parameter int W_S = 8,
    parameter int W_H = 8,
    parameter int N = 4,
    parameter int ACC_W = W_S + W_H + $clog2(N)
);

    localparam int W_P = W_S + W_H;

    logic clk = 0;
    logic rst = 1;
    logic clear = 0;
    logic en = 0;
    logic signed [W_S-1:0] sample = 0;
    logic signed [W_H-1:0] coeff = 0;
    wire signed [W_P-1:0] product;
    wire signed [ACC_W-1:0] acc;

    mac #(
        .W_S(W_S),
        .W_H(W_H),
        .N(N),
        .ACC_W(ACC_W)
    ) dut (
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

    localparam signed [W_S-1:0] S_MIN = {1'b1, {(W_S-1){1'b0}}};
    localparam signed [W_S-1:0] S_MAX = {1'b0, {(W_S-1){1'b1}}};
    localparam signed [W_H-1:0] H_MIN = {1'b1, {(W_H-1){1'b0}}};
    localparam signed [W_H-1:0] H_MAX = {1'b0, {(W_H-1){1'b1}}};

    function automatic longint ref_product(
        input logic signed [W_S-1:0] x,
        input logic signed [W_H-1:0] y
    );
        ref_product = longint'(x) * longint'(y);
    endfunction

    task automatic check_cycle(
        input logic clear_i,
        input logic en_i,
        input logic signed [W_S-1:0] sample_i,
        input logic signed [W_H-1:0] coeff_i,
        input longint exp_acc
    );
        longint exp_product;

        @(negedge clk);
        rst = 0;
        clear = clear_i;
        en = en_i;
        sample = sample_i;
        coeff = coeff_i;
        exp_product = ref_product(sample_i, coeff_i);
        #1;
        if (longint'(product) !== exp_product) begin
            $fatal(1,
                "FAIL product %0d * %0d expected %0d, got %0d",
                longint'(sample_i), longint'(coeff_i),
                exp_product, longint'(product));
        end

        @(posedge clk);
        #1;
        if (longint'(acc) !== exp_acc) begin
            $fatal(1,
                "FAIL acc expected %0d, got %0d (clear=%0b en=%0b)",
                exp_acc, longint'(acc), clear, en);
        end
        $display("PASS N=%0d W=%0d/%0d: product %0d acc %0d",
            N, W_S, W_H, longint'(product), longint'(acc));
    endtask

    initial begin
        longint running;
        longint full_scale;
        int i;

        $dumpfile("mac_cfg.vcd");
        $dumpvars(0, tb_mac_cfg);

        @(posedge clk);
        #1;
        if (acc !== '0)
            $fatal(1, "FAIL reset acc %0d", longint'(acc));
        $display("PASS reset acc=0 (ACC_W=%0d)", ACC_W);
        rst = 0;

        check_cycle(1'b0, 1'b1, W_S'(5), W_H'(3), 64'd15);
        check_cycle(1'b0, 1'b1, W_S'(5), -W_H'(2), 64'd5);
        check_cycle(1'b0, 1'b0, -W_S'(4), -W_H'(3), 64'd5);
        check_cycle(1'b1, 1'b1, W_S'(6), W_H'(7), 64'd0);

        full_scale = ref_product(S_MIN, H_MIN);
        running = 0;
        for (i = 0; i < N; i++) begin
            running += full_scale;
            check_cycle(1'b0, 1'b1, S_MIN, H_MIN, running);
        end

        running += ref_product(S_MIN, H_MAX);
        check_cycle(1'b0, 1'b1, S_MIN, H_MAX, running);

        check_cycle(1'b1, 1'b0, S_MAX, H_MAX, 64'd0);

        $display("ALL MAC CFG TESTS PASSED (N=%0d W_S=%0d W_H=%0d ACC_W=%0d)",
            N, W_S, W_H, ACC_W);
        $finish;
    end

endmodule
