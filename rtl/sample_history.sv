module sample_history (
    input  logic               clk,
    input  logic               rst,
    input  logic               sample_en,
    input  logic signed [7:0]  sample_in,
    input  logic        [1:0]  tap_idx,
    output logic signed [7:0]  sample_out
);

    // taps[0] is the newest sample. Four 8-bit taps are the prototype depth.
    // The proposed history is 64 samples of 16 bits.
    logic signed [7:0] taps [0:3];

    always_ff @(posedge clk) begin
        if (rst) begin
            taps[0] <= 8'sd0;
            taps[1] <= 8'sd0;
            taps[2] <= 8'sd0;
            taps[3] <= 8'sd0;
        end else if (sample_en) begin
            taps[0] <= sample_in;
            taps[1] <= taps[0];
            taps[2] <= taps[1];
            taps[3] <= taps[2];
        end
    end

    assign sample_out = taps[tap_idx];

endmodule
