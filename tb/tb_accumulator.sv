
`timescale 1ns/1ps

module tb_accumulator;

    logic clk = 0;
    logic rst = 1;
    logic clear = 0;
    logic en = 0;
    logic signed [7:0] d = 0;
    wire signed [15:0] acc;

    accumulator dut (
        .clk(clk),
        .rst(rst),
        .clear(clear),
        .en(en),
        .d(d),
        .acc(acc)
    );

    // Clock period = 10 ns
    always #5 clk = ~clk;

    initial begin
        $dumpfile("accumulator.vcd");
        $dumpvars(0, tb_accumulator);

        // Hold reset for first clock edge
        @(negedge clk);
        rst = 0;

        // Add 5
        d = 8'sd5;
        en = 1;
        @(negedge clk);

        // Add 3
        d = 8'sd3;
        @(negedge clk);

        // Hold the accumulated value
        en = 0;
        d = 8'sd7;
        @(negedge clk);

        // Add -2
        en = 1;
        d = -8'sd2;
        @(negedge clk);

        // Clear the accumulator
        clear = 1;
        en = 0;
        @(negedge clk);

        clear = 0;
        $finish;
    end

endmodule

