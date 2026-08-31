`timescale 1ns / 1ps
module inv_sqrt_2x2 (
    input  wire clk,
    input  wire reset,
    input  wire start,
    input  wire signed [31:0] a,
    input  wire signed [31:0] b,
    input  wire signed [31:0] c,
    output reg  done,
    output reg  signed [31:0] p,
    output reg  signed [31:0] q,
    output reg  signed [31:0] r
);
    reg signed [63:0] a64, b64, c64, trace, det, disc;
    reg signed [63:0] lambda1, lambda2;
    reg signed [31:0] inv_sqrt_l1, inv_sqrt_l2;
    reg [1:0] state;
    localparam IDLE=0, COMPUTE=1, FINISH=2;

    function [31:0] isqrt;
        input [63:0] val;
        integer i;
        reg [31:0] res;
        reg [63:0] trial, sq;
        begin
            res = 0;
            for (i = 31; i >= 0; i = i - 1) begin
                trial = res | (32'd1 << i);
                sq = trial * trial;
                if (sq <= val)
                    res = trial[31:0];
            end
            isqrt = res;
        end
    endfunction

    function signed [31:0] invsqrt_q16;
        input signed [63:0] lam;
        reg [31:0] s;
        begin
            if (lam < 64'sd1) s = 32'd1;
            else s = isqrt(lam);
            if (s < 32'd1) s = 32'd1;
            invsqrt_q16 = 32'sd65536 / $signed(s);
            if (invsqrt_q16 < 32'sd1) invsqrt_q16 = 32'sd1;
        end
    endfunction

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE; done <= 0;
            p <= 0; q <= 0; r <= 0;
        end else begin
            done <= 0;
            case (state)
                IDLE: if (start) begin
                    a64 = {{32{a[31]}}, a};
                    b64 = {{32{b[31]}}, b};
                    c64 = {{32{c[31]}}, c};
                    // drop 8 bits so sqrt fits Q16 1/sqrt
                    a64 = a64 >>> 8;
                    b64 = b64 >>> 8;
                    c64 = c64 >>> 8;
                    if (a64 < 64'sd1) a64 = 64'sd1;
                    if (c64 < 64'sd1) c64 = 64'sd1;
                    trace = a64 + c64;
                    det   = a64 * c64 - b64 * b64;
                    disc  = trace * trace - (64'sd4 * det);
                    if (disc < 0) disc = 0;
                    lambda1 = (trace + $signed({32'd0, isqrt(disc)})) >>> 1;
                    lambda2 = (trace - $signed({32'd0, isqrt(disc)})) >>> 1;
                    if (lambda1 < 64'sd1) lambda1 = 64'sd1;
                    if (lambda2 < 64'sd1) lambda2 = 64'sd1;
                    inv_sqrt_l1 = invsqrt_q16(lambda1);
                    inv_sqrt_l2 = invsqrt_q16(lambda2);
                    state <= COMPUTE;
                end
                COMPUTE: begin
                    if (a >= c) begin
                        p <= inv_sqrt_l1;
                        r <= inv_sqrt_l2;
                    end else begin
                        p <= inv_sqrt_l2;
                        r <= inv_sqrt_l1;
                    end
                    q <= 0;
                   // $display("INV2 a=%0d c=%0d p=%0d r=%0d l1=%0d l2=%0d",
                           //  a, c, (a>=c)?inv_sqrt_l1:inv_sqrt_l2,
                           //  (a>=c)?inv_sqrt_l2:inv_sqrt_l1, lambda1, lambda2);
                    state <= FINISH;
                end
                FINISH: begin
                    done <= 1;
                    state <= IDLE;
                end
            endcase
        end
    end
endmodule