`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 23.08.2026 22:25:51
// Design Name: 
// Module Name: iir_biquad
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
// Direct-form I SOS. Data Q8.15 (24b). Coeffs Q2.20 (24b).
// y = b0*x + b1*x1 + b2*x2 - a1*y1 - a2*y2
module iir_biquad (
    input  wire               clk,
    input  wire               reset,
    input  wire               in_valid,
    input  wire signed [23:0] x_in,
    input  wire signed [23:0] b0, b1, b2, a1, a2,
    output reg                out_valid,
    output reg  signed [23:0] y_out
);
    reg signed [23:0] x1, x2, y1, y2;
    reg signed [47:0] acc;
    function signed [23:0] sat24;
        input signed [47:0] v;
        begin
            if (v > 48'sd8388607)       sat24 = 24'sd8388607;
            else if (v < -48'sd8388608) sat24 = -24'sd8388608;
            else                        sat24 = v[23:0];
        end
    endfunction
    always @(posedge clk) begin
        if (reset) begin
            x1 <= 0; x2 <= 0; y1 <= 0; y2 <= 0;
            y_out <= 0; out_valid <= 0;
        end else begin
            out_valid <= in_valid;
            if (in_valid) begin
                acc = (b0 * x_in) + (b1 * x1) + (b2 * x2)
                    - (a1 * y1) - (a2 * y2);
                y_out <= sat24(acc >>> 20);
                x2 <= x1; x1 <= x_in;
                y2 <= y1; y1 <= sat24(acc >>> 20);
            end
        end
    end
endmodule
