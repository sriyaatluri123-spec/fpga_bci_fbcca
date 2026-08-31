`timescale 1ns / 1ps
module largest_sv_8x2 (
    input  wire clk,
    input  wire reset,
    input  wire start,
    input  wire signed [31:0] m0_0, m1_0, m2_0, m3_0, m4_0, m5_0, m6_0, m7_0,
    input  wire signed [31:0] m0_1, m1_1, m2_1, m3_1, m4_1, m5_1, m6_1, m7_1,
    output reg  signed [31:0] sigma_max,
    output reg  done
);
    localparam IDLE=0, ACC=1, EIG=2, SQRT=3, DONE_ST=4;
    localparam M_SHIFT = 4;
    reg [2:0] state;
    reg [2:0] ch;
    reg signed [63:0] a, b, c;
    reg signed [63:0] trace, det, disc, lambda_max;

    function signed [63:0] mul32;
        input signed [31:0] u, v;
        begin
            mul32 = $signed({{32{u[31]}}, u}) * $signed({{32{v[31]}}, v});
        end
    endfunction

    function [31:0] isqrt32;
        input [63:0] x;
        reg [63:0] m, y, bb, t;
        begin
            t = x; y = 0; m = 64'h4000000000000000;
            begin : lp
                integer i;
                for (i=0; i<32; i=i+1) begin
                    bb = y | m;
                    y = y >> 1;
                    if (t >= bb) begin
                        t = t - bb;
                        y = y | m;
                    end
                    m = m >> 2;
                end
            end
            isqrt32 = y[31:0];
        end
    endfunction

    wire signed [31:0] s0_0 = m0_0 >>> M_SHIFT;
    wire signed [31:0] s1_0 = m1_0 >>> M_SHIFT;
    wire signed [31:0] s2_0 = m2_0 >>> M_SHIFT;
    wire signed [31:0] s3_0 = m3_0 >>> M_SHIFT;
    wire signed [31:0] s4_0 = m4_0 >>> M_SHIFT;
    wire signed [31:0] s5_0 = m5_0 >>> M_SHIFT;
    wire signed [31:0] s6_0 = m6_0 >>> M_SHIFT;
    wire signed [31:0] s7_0 = m7_0 >>> M_SHIFT;
    wire signed [31:0] s0_1 = m0_1 >>> M_SHIFT;
    wire signed [31:0] s1_1 = m1_1 >>> M_SHIFT;
    wire signed [31:0] s2_1 = m2_1 >>> M_SHIFT;
    wire signed [31:0] s3_1 = m3_1 >>> M_SHIFT;
    wire signed [31:0] s4_1 = m4_1 >>> M_SHIFT;
    wire signed [31:0] s5_1 = m5_1 >>> M_SHIFT;
    wire signed [31:0] s6_1 = m6_1 >>> M_SHIFT;
    wire signed [31:0] s7_1 = m7_1 >>> M_SHIFT;

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE; done <= 0; sigma_max <= 0;
            a <= 0; b <= 0; c <= 0; ch <= 0;
        end else begin
            done <= 0;
            case (state)
                IDLE: if (start) begin
                    a <= 0; b <= 0; c <= 0; ch <= 0; state <= ACC;
                end
                ACC: begin
                    case (ch)
                        0: begin a<=a+mul32(s0_0,s0_0); b<=b+mul32(s0_0,s0_1); c<=c+mul32(s0_1,s0_1); end
                        1: begin a<=a+mul32(s1_0,s1_0); b<=b+mul32(s1_0,s1_1); c<=c+mul32(s1_1,s1_1); end
                        2: begin a<=a+mul32(s2_0,s2_0); b<=b+mul32(s2_0,s2_1); c<=c+mul32(s2_1,s2_1); end
                        3: begin a<=a+mul32(s3_0,s3_0); b<=b+mul32(s3_0,s3_1); c<=c+mul32(s3_1,s3_1); end
                        4: begin a<=a+mul32(s4_0,s4_0); b<=b+mul32(s4_0,s4_1); c<=c+mul32(s4_1,s4_1); end
                        5: begin a<=a+mul32(s5_0,s5_0); b<=b+mul32(s5_0,s5_1); c<=c+mul32(s5_1,s5_1); end
                        6: begin a<=a+mul32(s6_0,s6_0); b<=b+mul32(s6_0,s6_1); c<=c+mul32(s6_1,s6_1); end
                        default: begin a<=a+mul32(s7_0,s7_0); b<=b+mul32(s7_0,s7_1); c<=c+mul32(s7_1,s7_1); end
                    endcase
                    if (ch == 3'd7) state <= EIG;
                    else ch <= ch + 1'b1;
                end
                EIG: begin
                    trace = a + c;
                    det   = a*c - b*b;
                    disc  = trace*trace - (det <<< 2);
                    if (disc < 0) disc = 0;
                    lambda_max = (trace + $signed({32'd0, isqrt32(disc)})) >>> 1;
                    if (lambda_max < 0) lambda_max = 0;
                    state <= SQRT;
                end
                SQRT: begin
                    sigma_max <= isqrt32(lambda_max);
                    state <= DONE_ST;
                end
                DONE_ST: begin
                    done <= 1; state <= IDLE;
                   // $display("[%0t] SV a=%0d b=%0d c=%0d sigma=%0d", $time, a, b, c, sigma_max);
                end
            endcase
        end
    end
endmodule