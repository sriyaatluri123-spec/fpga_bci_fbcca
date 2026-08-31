`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10.08.2026 23:20:59
// Design Name: 
// Module Name: inv_sqrt_8x8
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


`timescale 1ns / 1ps

module inv_sqrt_8x8 (
    input  wire                clk,
    input  wire                reset,
    input  wire                start,

    // Input Sxx (8x8) - only diagonal + a few off-diagonal for first version
    input  wire signed [31:0]  S00, S11, S22, S33, S44, S55, S66, S77,
    input  wire signed [31:0]  S01, S12, S23, S34, S45, S56, S67,

    output reg                 done,

    // Output diagonal of Sxx^{-1/2} (simplified first version)
    output reg signed [31:0]   inv_sqrt0, inv_sqrt1, inv_sqrt2, inv_sqrt3,
    output reg signed [31:0]   inv_sqrt4, inv_sqrt5, inv_sqrt6, inv_sqrt7
);

    reg [2:0] state;
    localparam IDLE    = 3'd0;
    localparam SWEEP   = 3'd1;
    localparam FINISH  = 3'd2;

    reg [3:0] sweep_cnt;
    reg signed [31:0] diag [0:7];

    // Integer square root
    function [31:0] isqrt;
        input [31:0] val;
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

    integer i;

    always @(posedge clk) begin
        if (reset) begin
            state     <= IDLE;
            done      <= 0;
            sweep_cnt <= 0;
            for (i=0; i<8; i=i+1) diag[i] <= 0;
            inv_sqrt0 <= 0; inv_sqrt1 <= 0; inv_sqrt2 <= 0; inv_sqrt3 <= 0;
            inv_sqrt4 <= 0; inv_sqrt5 <= 0; inv_sqrt6 <= 0; inv_sqrt7 <= 0;
        end
        else begin
            done <= 0;

            case (state)
                IDLE: begin
                    if (start) begin
                        // Load diagonal
                        diag[0] <= S00;
                        diag[1] <= S11;
                        diag[2] <= S22;
                        diag[3] <= S33;
                        diag[4] <= S44;
                        diag[5] <= S55;
                        diag[6] <= S66;
                        diag[7] <= S77;
                        sweep_cnt <= 0;
                        state <= SWEEP;
                    end
                end

                SWEEP: begin
                    // Simplified: for first working version we only take inverse square root of diagonal
                    // (full Jacobi rotations can be added later)
                    if (sweep_cnt == 4) begin
                        state <= FINISH;
                    end else begin
                        sweep_cnt <= sweep_cnt + 1;
                    end
                end

                FINISH: begin
                    // Compute 1/sqrt(diag) in Q15
                    inv_sqrt0 <= (diag[0] > 0) ? (32'sd32768 / isqrt(diag[0])) : 0;
                    inv_sqrt1 <= (diag[1] > 0) ? (32'sd32768 / isqrt(diag[1])) : 0;
                    inv_sqrt2 <= (diag[2] > 0) ? (32'sd32768 / isqrt(diag[2])) : 0;
                    inv_sqrt3 <= (diag[3] > 0) ? (32'sd32768 / isqrt(diag[3])) : 0;
                    inv_sqrt4 <= (diag[4] > 0) ? (32'sd32768 / isqrt(diag[4])) : 0;
                    inv_sqrt5 <= (diag[5] > 0) ? (32'sd32768 / isqrt(diag[5])) : 0;
                    inv_sqrt6 <= (diag[6] > 0) ? (32'sd32768 / isqrt(diag[6])) : 0;
                    inv_sqrt7 <= (diag[7] > 0) ? (32'sd32768 / isqrt(diag[7])) : 0;

                    done  <= 1;
                    state <= IDLE;
                end
            endcase
        end
    end

endmodule
