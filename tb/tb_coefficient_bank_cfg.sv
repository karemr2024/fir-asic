`timescale 1ns/1ps

// One coefficient-bank configuration. Expected entries live in a software array.
module tb_coefficient_bank_cfg #(
    parameter int N = 4,
    parameter int W_H = 8,
    localparam int ADDR_W = (N <= 1) ? 1 : $clog2(N)
);

    logic clk = 0;
    logic rst = 1;
    logic coeff_we = 0;
    logic [ADDR_W-1:0] coeff_addr = 0;
    logic signed [W_H-1:0] coeff_in = 0;
    logic [ADDR_W-1:0] tap_idx = 0;
    wire signed [W_H-1:0] coeff_out;

    longint exp [0:N-1];

    coefficient_bank #(
        .N(N),
        .W_H(W_H)
    ) dut (
        .clk(clk),
        .rst(rst),
        .coeff_we(coeff_we),
        .coeff_addr(coeff_addr),
        .coeff_in(coeff_in),
        .tap_idx(tap_idx),
        .coeff_out(coeff_out)
    );

    always #5 clk = ~clk;

    localparam signed [W_H-1:0] H_MIN = {1'b1, {(W_H-1){1'b0}}};
    localparam signed [W_H-1:0] H_MAX = {1'b0, {(W_H-1){1'b1}}};

    task automatic check_all;
        for (int i = 0; i < N; i++) begin
            tap_idx = ADDR_W'(i);
            #1;
            if (longint'(coeff_out) !== exp[i]) begin
                $fatal(1, "FAIL N=%0d coeff %0d expected %0d, got %0d",
                    N, i, exp[i], longint'(coeff_out));
            end
        end
        if ((1 << ADDR_W) > N) begin
            tap_idx = ADDR_W'(N);
            #1;
            if (coeff_out !== '0)
                $fatal(1, "FAIL tap_idx=%0d should read 0, got %0d",
                    N, longint'(coeff_out));
            tap_idx = '1;
            #1;
            if (coeff_out !== '0)
                $fatal(1, "FAIL tap_idx=%0d should read 0, got %0d",
                    int'(tap_idx), longint'(coeff_out));
        end
    endtask

    task automatic model_reset;
        for (int i = 0; i < N; i++)
            exp[i] = 0;
    endtask

    task automatic write_coeff(
        input int addr,
        input logic signed [W_H-1:0] data
    );
        @(negedge clk);
        rst = 0;
        coeff_we = 1;
        coeff_addr = ADDR_W'(addr);
        coeff_in = data;
        tap_idx = ADDR_W'(addr);
        #1;
        if (longint'(coeff_out) !== exp[addr]) begin
            $fatal(1, "FAIL coeff %0d changed before the clock: expected %0d, got %0d",
                addr, exp[addr], longint'(coeff_out));
        end
        @(posedge clk);
        #1;
        coeff_we = 0;
        exp[addr] = longint'(data);
        check_all();
    endtask

    initial begin
        int i;

        $dumpfile("coefficient_bank_cfg.vcd");
        $dumpvars(0, tb_coefficient_bank_cfg);

        model_reset();
        coeff_we = 1;
        coeff_addr = ADDR_W'(N - 1);
        coeff_in = H_MIN;
        @(posedge clk);
        #1;
        coeff_we = 0;
        check_all();
        $display("PASS reset N=%0d W_H=%0d ADDR_W=%0d", N, W_H, ADDR_W);
        rst = 0;

        for (i = 0; i < N; i++) begin
            if (i % 2 == 0)
                write_coeff(i, W_H'(i + 1));
            else
                write_coeff(i, -W_H'(i + 1));
        end

        @(negedge clk);
        coeff_we = 0;
        coeff_addr = 0;
        coeff_in = H_MAX;
        @(posedge clk);
        #1;
        check_all();
        $display("PASS hold");

        write_coeff(0, H_MIN);
        write_coeff(N - 1, H_MAX);

        if ((1 << ADDR_W) > N) begin
            @(negedge clk);
            rst = 0;
            coeff_we = 1;
            coeff_addr = ADDR_W'(N);
            coeff_in = H_MIN;
            @(posedge clk);
            #1;
            coeff_we = 0;
            check_all();
            $display("PASS out-of-range write ignored");
        end

        @(negedge clk);
        rst = 1;
        coeff_we = 1;
        coeff_addr = 0;
        coeff_in = H_MAX;
        @(posedge clk);
        #1;
        coeff_we = 0;
        model_reset();
        check_all();
        $display("PASS reset cleared a full bank");

        $display("ALL COEFFICIENT BANK CFG TESTS PASSED (N=%0d W_H=%0d)", N, W_H);
        $finish;
    end

endmodule
