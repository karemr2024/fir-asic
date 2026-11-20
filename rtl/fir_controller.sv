module fir_controller #(
    parameter int N = 4,
    localparam int ADDR_W = (N <= 1) ? 1 : $clog2(N)
) (
    input  logic                 clk,
    input  logic                 rst,
    input  logic                 start,
    output logic [ADDR_W-1:0]    tap_idx,
    output logic                 mac_clear,
    output logic                 mac_en,
    output logic                 busy,
    output logic                 done
);

    // Moore outputs. fir_datapath samples them on the next rising edge.
    // CLEAR lasts one cycle. MAC then holds tap 0 through N-1 for one
    // cycle each. The last tap is N-1, not the all-ones address, so a
    // non-power-of-two N does not run extra cycles. done is the cycle
    // after the edge that samples tap N-1. start is looked at only in
    // IDLE, so a start that stays high leaves one idle cycle between
    // convolutions.
    localparam logic [1:0]
        ST_IDLE  = 2'd0,
        ST_CLEAR = 2'd1,
        ST_MAC   = 2'd2,
        ST_DONE  = 2'd3;

    logic [1:0] state;
    logic [ADDR_W-1:0] tap;

    always_ff @(posedge clk) begin
        if (rst) begin
            state <= ST_IDLE;
            tap   <= '0;
        end else begin
            case (state)
                ST_IDLE: begin
                    if (start)
                        state <= ST_CLEAR;
                end
                ST_CLEAR: begin
                    state <= ST_MAC;
                    tap   <= '0;
                end
                ST_MAC: begin
                    if (tap == ADDR_W'(N - 1)) begin
                        state <= ST_DONE;
                        tap   <= '0;
                    end else begin
                        tap <= tap + ADDR_W'(1);
                    end
                end
                ST_DONE: begin
                    state <= ST_IDLE;
                end
                default: begin
                    state <= ST_IDLE;
                    tap   <= '0;
                end
            endcase
        end
    end

    assign mac_clear = (state == ST_CLEAR);
    assign mac_en    = (state == ST_MAC);
    assign busy      = (state != ST_IDLE);
    assign done      = (state == ST_DONE);
    assign tap_idx   = tap;

    initial begin
        if (N < 1)
            $fatal(1, "fir_controller N must be >= 1, got %0d", N);
    end

endmodule
