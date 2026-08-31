`timescale 1ns / 1ps
module mean_center_simple (
    input wire clk,
    input wire reset,
    input wire start_accum,
    input wire start_sub,
    input wire signed [23:0] in_ch0, in_ch1, in_ch2, in_ch3,
    input wire signed [23:0] in_ch4, in_ch5, in_ch6, in_ch7,
    input wire sample_valid,
    input wire [10:0] num_samples,
    output reg signed [23:0] out_ch0, out_ch1, out_ch2, out_ch3,
    output reg signed [23:0] out_ch4, out_ch5, out_ch6, out_ch7,
    output reg out_valid,
    output reg accum_done,
    output reg sub_done
);
    reg signed [39:0] sum [0:7];
    reg signed [23:0] mean [0:7];
    reg [10:0] cnt;
    reg [1:0] state;
    localparam IDLE  = 2'd0;
    localparam ACCUM = 2'd1;
    localparam SUB   = 2'd2;
    integer i;

    wire signed [39:0] n_s = num_samples; // CRITICAL: signed divisor

    wire signed [39:0] total0 = sum[0] + in_ch0;
    wire signed [39:0] total1 = sum[1] + in_ch1;
    wire signed [39:0] total2 = sum[2] + in_ch2;
    wire signed [39:0] total3 = sum[3] + in_ch3;
    wire signed [39:0] total4 = sum[4] + in_ch4;
    wire signed [39:0] total5 = sum[5] + in_ch5;
    wire signed [39:0] total6 = sum[6] + in_ch6;
    wire signed [39:0] total7 = sum[7] + in_ch7;

    wire signed [23:0] mean0_w = total0 / n_s;
    wire signed [23:0] mean1_w = total1 / n_s;
    wire signed [23:0] mean2_w = total2 / n_s;
    wire signed [23:0] mean3_w = total3 / n_s;
    wire signed [23:0] mean4_w = total4 / n_s;
    wire signed [23:0] mean5_w = total5 / n_s;
    wire signed [23:0] mean6_w = total6 / n_s;
    wire signed [23:0] mean7_w = total7 / n_s;

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            cnt <= 0;
            accum_done <= 0;
            sub_done <= 0;
            out_valid <= 0;
            out_ch0 <= 0; out_ch1 <= 0; out_ch2 <= 0; out_ch3 <= 0;
            out_ch4 <= 0; out_ch5 <= 0; out_ch6 <= 0; out_ch7 <= 0;
            for (i = 0; i < 8; i = i + 1) begin
                sum[i]  <= 0;
                mean[i] <= 0;
            end
        end else begin
            accum_done <= 0;
            sub_done   <= 0;
            out_valid  <= 0;

            case (state)
                IDLE: begin
                    if (start_accum) begin
                        cnt <= 0;
                        for (i = 0; i < 8; i = i + 1)
                            sum[i] <= 0;
                        state <= ACCUM;
                    end else if (start_sub) begin
                        cnt <= 0;
                        state <= SUB;
                    end
                end

                ACCUM: begin
                    if (sample_valid) begin
                        if (cnt == num_samples - 1) begin
                            mean[0] <= mean0_w;
                            mean[1] <= mean1_w;
                            mean[2] <= mean2_w;
                            mean[3] <= mean3_w;
                            mean[4] <= mean4_w;
                            mean[5] <= mean5_w;
                            mean[6] <= mean6_w;
                            mean[7] <= mean7_w;
                            accum_done <= 1;
                           
                            state <= IDLE;
                        end else begin
                            sum[0] <= sum[0] + in_ch0;
                            sum[1] <= sum[1] + in_ch1;
                            sum[2] <= sum[2] + in_ch2;
                            sum[3] <= sum[3] + in_ch3;
                            sum[4] <= sum[4] + in_ch4;
                            sum[5] <= sum[5] + in_ch5;
                            sum[6] <= sum[6] + in_ch6;
                            sum[7] <= sum[7] + in_ch7;
                            cnt <= cnt + 1;
                        end
                    end
                end

                SUB: begin
                    if (sample_valid) begin
                        out_ch0 <= in_ch0 - mean[0];
                        out_ch1 <= in_ch1 - mean[1];
                        out_ch2 <= in_ch2 - mean[2];
                        out_ch3 <= in_ch3 - mean[3];
                        out_ch4 <= in_ch4 - mean[4];
                        out_ch5 <= in_ch5 - mean[5];
                        out_ch6 <= in_ch6 - mean[6];
                        out_ch7 <= in_ch7 - mean[7];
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