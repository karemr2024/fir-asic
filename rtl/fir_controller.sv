module fir_controller (
    input  logic       clk,
    input  logic       rst,
    input  logic       start,
    output logic [1:0] tap_idx,
    output logic       mac_clear,
    output logic       mac_en,
    output logic       busy,
    output logic       done
);

    // Moore outputs. fir_datapath samples them on the next rising edge.
    // CLEAR lasts one cycle. MAC then holds tap 0, 1, 2, and 3 for one
    // cycle each, which is one accumulation per tap. done is the cycle
    // after the edge that samples tap 3. start is looked at only in IDLE,
    // so a start that stays high leaves one idle cycle between convolutions.
    localparam logic [1:0]
        ST_IDLE  = 2'd0,
        ST_CLEAR = 2'd1,
        ST_MAC   = 2'd2,
        ST_DONE  = 2'd3;

    logic [1:0] state;
    logic [1:0] tap;

    always_ff @(posedge clk) begin
        if (rst) begin
            state <= ST_IDLE;
            tap   <= 2'd0;
        end else begin
            case (state)
                ST_IDLE: begin
                    if (start)
                        state <= ST_CLEAR;
                end
                ST_CLEAR: begin
                    state <= ST_MAC;
                    tap   <= 2'd0;
                end
                ST_MAC: begin
                    if (tap == 2'd3) begin
                        state <= ST_DONE;
                        tap   <= 2'd0;
                    end else begin
                        tap <= tap + 2'd1;
                    end
                end
                ST_DONE: begin
                    state <= ST_IDLE;
                end
                default: begin
                    state <= ST_IDLE;
                    tap   <= 2'd0;
                end
            endcase
        end
    end

    assign mac_clear = (state == ST_CLEAR);
    assign mac_en    = (state == ST_MAC);
    assign busy      = (state != ST_IDLE);
    assign done      = (state == ST_DONE);
    assign tap_idx   = tap;

endmodule
