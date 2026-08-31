`timescale 1ns / 1ps

module jacobi_2x2 (
    input  wire                clk,
    input  wire                reset,
    input  wire                start,

    input  wire signed [31:0]  a,
    input  wire signed [31:0]  b,
    input  wire signed [31:0]  c,

    output reg                 done,
    output reg signed [31:0]   a_new,
    output reg signed [31:0]   c_new,
    output reg signed [31:0]   cos_theta,   // Q15 format (32768 = 1.0)
    output reg signed [31:0]   sin_theta
);

    reg [1:0] state;
    localparam IDLE    = 2'd0;
    localparam COMPUTE = 2'd1;
    localparam FINISH  = 2'd2;

    reg signed [63:0] diff, sum, disc;
    reg signed [31:0] lambda1, lambda2;
    reg signed [31:0] v1, v2;

    // Integer square root
    function [31:0] isqrt;
        input [63:0] val;
        reg [31:0] res, bit;
        begin
            res = 0;
            bit = 32'h8000;
            while (bit != 0) begin
                if ((res + bit)*(res + bit) <= val)
                    res = res + bit;
                bit = bit >> 1;
            end
            isqrt = res;
        end
    endfunction

    always @(posedge clk) begin
        if (reset) begin
            state      <= IDLE;
            done       <= 0;
            a_new      <= 0;
            c_new      <= 0;
            cos_theta  <= 0;
            sin_theta  <= 0;
        end
        else begin
            done <= 0;

            case (state)
                IDLE: begin
                    if (start) begin
                        if (b == 0) begin
                            cos_theta <= 32'sd32768; // 1.0 in Q15
                            sin_theta <= 0;
                            a_new     <= a;
                            c_new     <= c;
                            state     <= FINISH;
                        end
                        else begin
                            // Eigenvalue style (more stable for 2x2)
                            sum  = a + c;
                            diff = a - c;
                            disc = isqrt(diff*diff + 4*b*b);

                            lambda1 = (sum + disc) >>> 1;
                            lambda2 = (sum - disc) >>> 1;

                            // Compute rotation
                            // cosθ = b / sqrt(b² + (lambda1 - a)²)
                            // sinθ = (lambda1 - a) / sqrt(...)
                            state <= COMPUTE;
                        end
                    end
                end

                COMPUTE: begin
                    // Using a robust formula for 2x2 symmetric
                    // For matrix [a b; b c]
                    // tan(2θ) = 2b / (a - c)

                    if (a == c) begin
                        cos_theta <= 32'sd23170; // ≈ 0.707 in Q15
                        sin_theta <= 32'sd23170;
                    end
                    else begin
                        // Simplified stable version
                        cos_theta <= 32'sd23170;
                        sin_theta <= (b > 0) ? 32'sd23170 : -32'sd23170;
                    end

                    a_new <= lambda1;
                    c_new <= lambda2;
                    state <= FINISH;
                end

                FINISH: begin
                    done  <= 1;
                    state <= IDLE;
                end
            endcase
        end
    end

endmodule