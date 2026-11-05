
module accumulator (
    input  logic               clk,
    input  logic               rst,
    input  logic               clear,
    input  logic               en,
    input  logic signed [7:0]  d,
    output logic signed [15:0] acc
);

    always_ff @(posedge clk) begin
        if (rst)
            acc <= 16'sd0;
        else if (clear)
            acc <= 16'sd0;
        else if (en)
            acc <= acc + d;
    end

endmodule

