`timescale 1ns / 1ps

module ref_signal_gen (
    input  wire                clk,
    input  wire                reset,
    input  wire                start,
    input  wire [5:0]          target_idx,
    input  wire [10:0]         time_index,

    output reg  signed [15:0]  sin_h1, cos_h1,
    output reg  signed [15:0]  sin_h2, cos_h2,
    output reg  signed [15:0]  sin_h3, cos_h3,
    output reg  signed [15:0]  sin_h4, cos_h4,
    output reg  signed [15:0]  sin_h5, cos_h5,
    output reg                 done
);

    wire [15:0] freq_q88;
    wire [15:0] phase_q412;

    ref_rom u_rom (
        .target_idx (target_idx),
        .freq_out   (freq_q88),
        .phase_out  (phase_q412)
    );

    reg                cordic_start;
    reg  [15:0]        cordic_angle;
    wire signed [15:0] cordic_sin, cordic_cos;
    wire               cordic_busy, cordic_done;

    cordic u_cordic (
        .clk      (clk),
        .reset    (reset),
        .start    (cordic_start),
        .angle_in (cordic_angle),
        .sin_out  (cordic_sin),
        .cos_out  (cordic_cos),
        .busy     (cordic_busy),
        .done     (cordic_done)
    );

    //--------------------------------------------------
    // Angle calculation
    //--------------------------------------------------
    function [15:0] calc_angle;
        input [15:0] freq;
        input [10:0] t;
        input [2:0]  harm;
        input [15:0] phase;
        reg [31:0] temp;
        begin
            temp = (freq * 32'd262) >> 8;
            temp = temp * harm * t;
            temp = temp + ((phase * 32'd5) >> 1);
            calc_angle = temp[15:0];
        end
    endfunction

    //--------------------------------------------------
    // State machine with forced same angle at t=0
    //--------------------------------------------------
    localparam IDLE   = 3'd0;
    localparam WAIT1  = 3'd1;
    localparam WAIT2  = 3'd2;
    localparam WAIT3  = 3'd3;
    localparam WAIT4  = 3'd4;
    localparam WAIT5  = 3'd5;
    localparam FINISH = 3'd6;

    reg [2:0]  state;
    reg [15:0] fixed_angle;   // used when time_index == 0
    reg        use_fixed;

    always @(posedge clk) begin
        if (reset) begin
            state        <= IDLE;
            cordic_start <= 0;
            cordic_angle <= 0;
            fixed_angle  <= 0;
            use_fixed    <= 0;
            done         <= 0;

            sin_h1 <= 0; cos_h1 <= 0;
            sin_h2 <= 0; cos_h2 <= 0;
            sin_h3 <= 0; cos_h3 <= 0;
            sin_h4 <= 0; cos_h4 <= 0;
            sin_h5 <= 0; cos_h5 <= 0;
        end
        else begin
            cordic_start <= 0;
            done         <= 0;

            case (state)

                IDLE: begin
                    if (start) begin
                        if (time_index == 0) begin
                            // Force same angle for all harmonics
                            fixed_angle <= (phase_q412 * 32'd5) >> 1;
                            use_fixed   <= 1;
                            cordic_angle <= (phase_q412 * 32'd5) >> 1;
                        end else begin
                            use_fixed   <= 0;
                            cordic_angle <= calc_angle(freq_q88, time_index, 3'd1, phase_q412);
                        end
                        cordic_start <= 1;
                        state <= WAIT1;
                    end
                end

                WAIT1: begin
                    if (cordic_done) begin
                        sin_h1 <= cordic_sin;
                        cos_h1 <= cordic_cos;

                        if (use_fixed)
                            cordic_angle <= fixed_angle;
                        else
                            cordic_angle <= calc_angle(freq_q88, time_index, 3'd2, phase_q412);

                        cordic_start <= 1;
                        state <= WAIT2;
                    end
                end

                WAIT2: begin
                    if (cordic_done) begin
                        sin_h2 <= cordic_sin;
                        cos_h2 <= cordic_cos;

                        if (use_fixed)
                            cordic_angle <= fixed_angle;
                        else
                            cordic_angle <= calc_angle(freq_q88, time_index, 3'd3, phase_q412);

                        cordic_start <= 1;
                        state <= WAIT3;
                    end
                end

                WAIT3: begin
                    if (cordic_done) begin
                        sin_h3 <= cordic_sin;
                        cos_h3 <= cordic_cos;

                        if (use_fixed)
                            cordic_angle <= fixed_angle;
                        else
                            cordic_angle <= calc_angle(freq_q88, time_index, 3'd4, phase_q412);

                        cordic_start <= 1;
                        state <= WAIT4;
                    end
                end

                WAIT4: begin
                    if (cordic_done) begin
                        sin_h4 <= cordic_sin;
                        cos_h4 <= cordic_cos;

                        if (use_fixed)
                            cordic_angle <= fixed_angle;
                        else
                            cordic_angle <= calc_angle(freq_q88, time_index, 3'd5, phase_q412);

                        cordic_start <= 1;
                        state <= WAIT5;
                    end
                end

                WAIT5: begin
                    if (cordic_done) begin
                        sin_h5 <= cordic_sin;
                        cos_h5 <= cordic_cos;
                        state  <= FINISH;
                    end
                end

                FINISH: begin
                    done  <= 1;
                    state <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule