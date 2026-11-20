`timescale 1ns/1ps

// Shift-register history for one (N, W_S). The expected taps are a
// software copy of the samples, updated independently of the RTL.
module tb_sample_history_cfg #(
    parameter int N = 4,
    parameter int W_S = 8,
    localparam int ADDR_W = (N <= 1) ? 1 : $clog2(N)
);

    logic clk = 0;
    logic rst = 1;
    logic sample_en = 0;
    logic signed [W_S-1:0] sample_in = 0;
    logic [ADDR_W-1:0] tap_idx = 0;
    wire signed [W_S-1:0] sample_out;

    longint exp [0:N-1];

    sample_history #(
        .N(N),
        .W_S(W_S)
    ) dut (
        .clk(clk),
        .rst(rst),
        .sample_en(sample_en),
        .sample_in(sample_in),
        .tap_idx(tap_idx),
        .sample_out(sample_out)
    );

    always #5 clk = ~clk;

    localparam signed [W_S-1:0] S_MIN = {1'b1, {(W_S-1){1'b0}}};
    localparam signed [W_S-1:0] S_MAX = {1'b0, {(W_S-1){1'b1}}};

    task automatic check_all;
        for (int i = 0; i < N; i++) begin
            tap_idx = ADDR_W'(i);
            #1;
            if (longint'(sample_out) !== exp[i]) begin
                $fatal(1, "FAIL N=%0d tap %0d expected %0d, got %0d",
                    N, i, exp[i], longint'(sample_out));
            end
        end
        if ((1 << ADDR_W) > N) begin
            tap_idx = ADDR_W'(N);
            #1;
            if (sample_out !== '0)
                $fatal(1, "FAIL tap_idx=%0d should read 0, got %0d",
                    N, longint'(sample_out));
            tap_idx = '1;
            #1;
            if (sample_out !== '0)
                $fatal(1, "FAIL tap_idx=%0d should read 0, got %0d",
                    int'(tap_idx), longint'(sample_out));
        end
    endtask

    task automatic model_reset;
        for (int i = 0; i < N; i++)
            exp[i] = 0;
    endtask

    task automatic model_shift(input longint value);
        for (int i = N - 1; i > 0; i--)
            exp[i] = exp[i-1];
        exp[0] = value;
    endtask

    task automatic shift_sample(input logic signed [W_S-1:0] value);
        @(negedge clk);
        rst = 0;
        sample_en = 1;
        sample_in = value;
        @(posedge clk);
        #1;
        sample_en = 0;
        model_shift(longint'(value));
        check_all();
    endtask

    initial begin
        int k;

        $dumpfile("sample_history_cfg.vcd");
        $dumpvars(0, tb_sample_history_cfg);

        model_reset();
        sample_en = 1;
        sample_in = S_MIN;
        @(posedge clk);
        #1;
        sample_en = 0;
        check_all();
        $display("PASS reset N=%0d W_S=%0d ADDR_W=%0d", N, W_S, ADDR_W);
        rst = 0;

        for (k = 1; k <= N; k++)
            shift_sample(W_S'(k));

        @(negedge clk);
        sample_en = 0;
        sample_in = S_MAX;
        @(posedge clk);
        #1;
        check_all();
        $display("PASS hold");

        shift_sample(S_MIN);
        shift_sample(S_MAX);

        @(negedge clk);
        rst = 1;
        sample_en = 1;
        sample_in = S_MAX;
        @(posedge clk);
        #1;
        sample_en = 0;
        model_reset();
        check_all();
        $display("PASS reset cleared a full history");

        $display("ALL SAMPLE HISTORY CFG TESTS PASSED (N=%0d W_S=%0d)", N, W_S);
        $finish;
    end

endmodule
