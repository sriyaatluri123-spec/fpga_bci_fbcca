`timescale 1ns / 1ps
module mean_center_2ch_simple (
    input wire clk,
    input wire reset,
    input wire start_accum,
    input wire start_sub,
    input wire signed [15:0] in_sin,
    input wire signed [15:0] in_cos,
    input wire sample_valid,
    input wire [10:0] num_samples,
    output reg signed [15:0] out_sin,
    output reg signed [15:0] out_cos,
    output reg out_valid,
    output reg accum_done,
    output reg sub_done
);
    reg signed [31:0] sum_sin, sum_cos;
    reg signed [15:0] mean_sin, mean_cos;
    reg [10:0] cnt;
    reg [1:0] state;
    localparam IDLE  = 2'd0;
    localparam ACCUM = 2'd1;
    localparam SUB   = 2'd2;

    wire signed [31:0] n_s = num_samples; // CRITICAL: signed divisor

    wire signed [31:0] total_sin = sum_sin + in_sin;
    wire signed [31:0] total_cos = sum_cos + in_cos;
    wire signed [15:0] mean_sin_w = total_sin / n_s;
    wire signed [15:0] mean_cos_w = total_cos / n_s;

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            cnt <= 0;
            sum_sin <= 0;
            sum_cos <= 0;
            mean_sin <= 0;
            mean_cos <= 0;
            out_sin <= 0;
            out_cos <= 0;
            out_valid <= 0;
            accum_done <= 0;
            sub_done <= 0;
        end else begin
            accum_done <= 0;
            sub_done   <= 0;
            out_valid  <= 0;

            case (state)
                IDLE: begin
                    if (start_accum) begin
                        cnt <= 0;
                        sum_sin <= 0;
                        sum_cos <= 0;
                        state <= ACCUM;
                    end else if (start_sub) begin
                        cnt <= 0;
                        state <= SUB;
                    end
                end

                ACCUM: begin
                    if (sample_valid) begin
                        if (cnt == num_samples - 1) begin
                            mean_sin <= mean_sin_w;
                            mean_cos <= mean_cos_w;
                            accum_done <= 1;
                           
                            state <= IDLE;
                        end else begin
                            sum_sin <= sum_sin + in_sin;
                            sum_cos <= sum_cos + in_cos;
                            cnt <= cnt + 1;
                        end
                    end
                end

                SUB: begin
                    if (sample_valid) begin
                        out_sin <= in_sin - mean_sin;
                        out_cos <= in_cos - mean_cos;
                        out_valid <= 1;
                        if (cnt == num_samples - 1) begin
                            sub_done <= 1;
                            state <= IDLE;
                        end else
                            cnt <= cnt + 1;
                    end
                end
            endcase
        end
    end
endmodule