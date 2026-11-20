`timescale 1ns/1ps

// Manual datapath. The convolution sum is a software loop over the
// values this bench wrote, not a readback of the accumulator.
module tb_fir_datapath_cfg #(
    parameter int N = 4,
    parameter int W_S = 8,
    parameter int W_H = 8,
    parameter int ACC_W = W_S + W_H + $clog2(N),
    localparam int ADDR_W = (N <= 1) ? 1 : $clog2(N),
    localparam int W_P = W_S + W_H
);

    logic clk = 0;
    logic rst = 1;
    logic sample_en = 0;
    logic signed [W_S-1:0] sample_in = 0;
    logic coeff_we = 0;
    logic [ADDR_W-1:0] coeff_addr = 0;
    logic signed [W_H-1:0] coeff_in = 0;
    logic mac_clear = 0;
    logic mac_en = 0;
    logic [ADDR_W-1:0] tap_idx = 0;
    wire signed [W_S-1:0] sample_out;
    wire signed [W_H-1:0] coeff_out;
    wire signed [W_P-1:0] product;
    wire signed [ACC_W-1:0] acc;

    longint h [0:N-1];
    longint s_time [0:N-1];

    fir_datapath #(
        .N(N),
        .W_S(W_S),
        .W_H(W_H),
        .ACC_W(ACC_W)
    ) dut (
        .clk(clk),
        .rst(rst),
        .sample_en(sample_en),
        .sample_in(sample_in),
        .coeff_we(coeff_we),
        .coeff_addr(coeff_addr),
        .coeff_in(coeff_in),
        .mac_clear(mac_clear),
        .mac_en(mac_en),
        .tap_idx(tap_idx),
        .sample_out(sample_out),
        .coeff_out(coeff_out),
        .product(product),
        .acc(acc)
    );

    always #5 clk = ~clk;

    localparam signed [W_S-1:0] S_MIN = {1'b1, {(W_S-1){1'b0}}};
    localparam signed [W_H-1:0] H_MIN = {1'b1, {(W_H-1){1'b0}}};
    localparam signed [W_H-1:0] H_MAX = {1'b0, {(W_H-1){1'b1}}};

    function automatic longint ref_sum;
        longint sum;
        sum = 0;
        for (int j = 0; j < N; j++)
            sum += s_time[N - 1 - j] * h[j];
        return sum;
    endfunction

    task automatic check_storage;
        for (int j = 0; j < N; j++) begin
            tap_idx = ADDR_W'(j);
            #1;
            if (longint'(sample_out) !== s_time[N - 1 - j])
                $fatal(1, "FAIL tap %0d sample expected %0d, got %0d",
                    j, s_time[N - 1 - j], longint'(sample_out));
            if (longint'(coeff_out) !== h[j])
                $fatal(1, "FAIL tap %0d coeff expected %0d, got %0d",
                    j, h[j], longint'(coeff_out));
        end
        if ((1 << ADDR_W) > N) begin
            tap_idx = ADDR_W'(N);
            #1;
            if (sample_out !== '0 || coeff_out !== '0)
                $fatal(1, "FAIL tap_idx=%0d should read zeros", N);
        end
    endtask

    task automatic write_coeff(input int addr, input logic signed [W_H-1:0] data);
        @(negedge clk);
        rst = 0;
        sample_en = 0;
        coeff_we = 1;
        coeff_addr = ADDR_W'(addr);
        coeff_in = data;
        mac_clear = 0;
        mac_en = 0;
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
        mac_clear = 0;
        mac_en = 0;
        @(posedge clk);
        #1;
        sample_en = 0;
        for (int i = 0; i < N - 1; i++)
            s_time[i] = s_time[i + 1];
        s_time[N - 1] = longint'(data);
    endtask

    task automatic run_dot;
        longint running;
        running = 0;
        @(negedge clk);
        mac_clear = 1;
        mac_en = 1;
        sample_en = 0;
        coeff_we = 0;
        sample_in = S_MIN;
        coeff_in = H_MAX;
        tap_idx = 0;
        @(posedge clk);
        #1;
        mac_clear = 0;
        mac_en = 0;
        if (acc !== '0)
            $fatal(1, "FAIL clear left acc=%0d", longint'(acc));

        for (int j = 0; j < N; j++) begin
            @(negedge clk);
            mac_clear = 0;
            mac_en = 1;
            tap_idx = ADDR_W'(j);
            sample_en = 0;
            coeff_we = 0;
            #1;
            if (longint'(sample_out) !== s_time[N - 1 - j] ||
                longint'(coeff_out) !== h[j]) begin
                $fatal(1, "FAIL tap %0d operands sample %0d coeff %0d",
                    j, longint'(sample_out), longint'(coeff_out));
            end
            if (longint'(product) !== s_time[N - 1 - j] * h[j])
                $fatal(1, "FAIL tap %0d product %0d", j, longint'(product));
            @(posedge clk);
            #1;
            running += s_time[N - 1 - j] * h[j];
            mac_en = 0;
            if (longint'(acc) !== running)
                $fatal(1, "FAIL tap %0d acc expected %0d, got %0d",
                    j, running, longint'(acc));
        end
        if (longint'(acc) !== ref_sum())
            $fatal(1, "FAIL final acc %0d, software %0d", longint'(acc), ref_sum());
        check_storage();
    endtask

    initial begin
        int j;

        $dumpfile("fir_datapath_cfg.vcd");
        $dumpvars(0, tb_fir_datapath_cfg);

        for (j = 0; j < N; j++) begin
            h[j] = 0;
            s_time[j] = 0;
        end

        sample_en = 1;
        coeff_we = 1;
        mac_en = 1;
        @(posedge clk);
        #1;
        if (acc !== '0)
            $fatal(1, "FAIL reset acc=%0d", longint'(acc));
        check_storage();
        $display("PASS reset N=%0d W_S=%0d W_H=%0d ACC_W=%0d", N, W_S, W_H, ACC_W);
        rst = 0;

        for (j = 0; j < N; j++) begin
            if (j % 2 == 0)
                write_coeff(j, W_H'(j + 1));
            else
                write_coeff(j, -W_H'(j + 1));
        end
        for (j = 0; j < N; j++) begin
            if (j % 2 == 0)
                shift_sample(-W_S'(j + 3));
            else
                shift_sample(W_S'(j + 3));
        end
        run_dot();
        $display("PASS first convolution %0d", ref_sum());

        write_coeff(0, H_MIN);
        shift_sample(S_MIN);
        run_dot();
        $display("PASS second convolution %0d", ref_sum());

        $display("ALL FIR DATAPATH CFG TESTS PASSED (N=%0d W_S=%0d W_H=%0d ACC_W=%0d)",
            N, W_S, W_H, ACC_W);
        $finish;
    end

endmodule
