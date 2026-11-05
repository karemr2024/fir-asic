
`timescale 1ns/1ps

module tb_register8;

    logic clk = 0;
    logic rst = 1;
    logic en  = 0;
    logic [7:0] d = 0;
    wire  [7:0] q;

    register8 dut (
        .clk(clk),
        .rst(rst),
        .en(en),
        .d(d),
        .q(q)
    );

    always #5 clk = ~clk;

    initial begin
        $dumpfile("waveform.vcd");
        $dumpvars(0, tb_register8);

        #12 rst = 0;
        #3  en = 1; d = 8'd42;
        #10 en = 0; d = 8'd99;
        #10 en = 1; d = 8'd17;
        #10;

        $finish;
    end

endmodule

