`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 23.08.2026 22:30:16
// Design Name: 
// Module Name: fb_iir_1ch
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
// 4th-order Butterworth BP, 1 channel.
// band_sel: 0=8-90, 1=16-90, 2=24-90, 3=32-90, 4=40-90
module fb_iir_1ch (
    input  wire               clk,
    input  wire               reset,
    input  wire         [2:0] band_sel,
    input  wire               in_valid,
    input  wire signed [23:0] x_in,
    output wire               out_valid,
    output wire signed [23:0] y_out
);
    reg signed [23:0] b0_0,b1_0,b2_0,a1_0,a2_0;
    reg signed [23:0] b0_1,b1_1,b2_1,a1_1,a2_1;
    reg signed [23:0] b0_2,b1_2,b2_2,a1_2,a2_2;
    reg signed [23:0] b0_3,b1_3,b2_3,a1_3,a2_3;
    wire v1,v2,v3;
    wire signed [23:0] y1,y2,y3;
    always @(*) begin
        case (band_sel)
            3'd0: begin
                b0_0=24'sd233531;  b1_0=24'sd467061;   b2_0=24'sd233531;  a1_0=24'sd705405;   a2_0=24'sd159175;
                b0_1=24'sd1048576; b1_1=24'sd2097152;  b2_1=24'sd1048576; a1_1=24'sd1038263;  a2_1=24'sd598688;
                b0_2=24'sd1048576; b1_2=-24'sd2097152; b2_2=24'sd1048576; a1_2=-24'sd1710330; a2_2=24'sd703530;
                b0_3=24'sd1048576; b1_3=-24'sd2097152; b2_3=24'sd1048576; a1_3=-24'sd1917593; a2_3=24'sd909402;
            end
            3'd1: begin
                b0_0=24'sd167962;  b1_0=24'sd335924;   b2_0=24'sd167962;  a1_0=24'sd622678;   a2_0=24'sd149784;
                b0_1=24'sd1048576; b1_1=-24'sd2097152; b2_1=24'sd1048576; a1_1=-24'sd1326809; a2_1=24'sd445531;
                b0_2=24'sd1048576; b1_2=24'sd2097152;  b2_2=24'sd1048576; a1_2=24'sd1048398;  a2_2=24'sd628394;
                b0_3=24'sd1048576; b1_3=-24'sd2097152; b2_3=24'sd1048576; a1_3=-24'sd1704939; a2_3=24'sd810575;
            end
            3'd2: begin
                b0_0=24'sd116964;  b1_0=24'sd233927;   b2_0=24'sd116964;  a1_0=24'sd547546;   a2_0=24'sd160679;
                b0_1=24'sd1048576; b1_1=-24'sd2097152; b2_1=24'sd1048576; a1_1=-24'sd955860;  a2_1=24'sd283981;
                b0_2=24'sd1048576; b1_2=24'sd2097152;  b2_2=24'sd1048576; a1_2=24'sd1062292;  a2_2=24'sd659911;
                b0_3=24'sd1048576; b1_3=-24'sd2097152; b2_3=24'sd1048576; a1_3=-24'sd1462965; a2_3=24'sd746456;
            end
            3'd3: begin
                b0_0=24'sd77935;   b1_0=24'sd155869;   b2_0=24'sd77935;   a1_0=24'sd514762;   a2_0=24'sd205694;
                b0_1=24'sd1048576; b1_1=-24'sd2097152; b2_1=24'sd1048576; a1_1=-24'sd626960;  a2_1=24'sd228596;
                b0_2=24'sd1048576; b1_2=24'sd2097152;  b2_2=24'sd1048576; a1_2=24'sd1079629;  a2_2=24'sd693220;
                b0_3=24'sd1048576; b1_3=-24'sd2097152; b2_3=24'sd1048576; a1_3=-24'sd1194256; a2_3=24'sd712195;
            end
            default: begin
                b0_0=24'sd48846;   b1_0=-24'sd97691;   b2_0=24'sd48846;   a1_0=-24'sd349702;  a2_0=24'sd253893;
                b0_1=24'sd1048576; b1_1=24'sd2097152;  b2_1=24'sd1048576; a1_1=24'sd539243;   a2_1=24'sd279704;
                b0_2=24'sd1048576; b1_2=-24'sd2097152; b2_2=24'sd1048576; a1_2=-24'sd900645;  a2_2=24'sd703805;
                b0_3=24'sd1048576; b1_3=24'sd2097152;  b2_3=24'sd1048576; a1_3=24'sd1100289;  a2_3=24'sd728512;
            end
        endcase
    end
    iir_biquad u0 (.clk(clk),.reset(reset),.in_valid(in_valid),.x_in(x_in),
        .b0(b0_0),.b1(b1_0),.b2(b2_0),.a1(a1_0),.a2(a2_0),.out_valid(v1),.y_out(y1));
    iir_biquad u1 (.clk(clk),.reset(reset),.in_valid(v1),.x_in(y1),
        .b0(b0_1),.b1(b1_1),.b2(b2_1),.a1(a1_1),.a2(a2_1),.out_valid(v2),.y_out(y2));
    iir_biquad u2 (.clk(clk),.reset(reset),.in_valid(v2),.x_in(y2),
        .b0(b0_2),.b1(b1_2),.b2(b2_2),.a1(a1_2),.a2(a2_2),.out_valid(v3),.y_out(y3));
    iir_biquad u3 (.clk(clk),.reset(reset),.in_valid(v3),.x_in(y3),
        .b0(b0_3),.b1(b1_3),.b2(b2_3),.a1(a1_3),.a2(a2_3),.out_valid(out_valid),.y_out(y_out));
endmodule
