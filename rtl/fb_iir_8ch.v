`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 23.08.2026 22:55:31
// Design Name: 
// Module Name: fb_iir_8ch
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
module fb_iir_8ch (
    input  wire               clk,
    input  wire               reset,
    input  wire         [2:0] band_sel,
    input  wire               in_valid,
    input  wire signed [23:0] x0, x1, x2, x3, x4, x5, x6, x7,
    output wire               out_valid,
    output wire signed [23:0] y0, y1, y2, y3, y4, y5, y6, y7
);
    wire v1,v2,v3,v4,v5,v6,v7;
    fb_iir_1ch c0 (.clk(clk),.reset(reset),.band_sel(band_sel),.in_valid(in_valid),.x_in(x0),.out_valid(out_valid),.y_out(y0));
    fb_iir_1ch c1 (.clk(clk),.reset(reset),.band_sel(band_sel),.in_valid(in_valid),.x_in(x1),.out_valid(v1),.y_out(y1));
    fb_iir_1ch c2 (.clk(clk),.reset(reset),.band_sel(band_sel),.in_valid(in_valid),.x_in(x2),.out_valid(v2),.y_out(y2));
    fb_iir_1ch c3 (.clk(clk),.reset(reset),.band_sel(band_sel),.in_valid(in_valid),.x_in(x3),.out_valid(v3),.y_out(y3));
    fb_iir_1ch c4 (.clk(clk),.reset(reset),.band_sel(band_sel),.in_valid(in_valid),.x_in(x4),.out_valid(v4),.y_out(y4));
    fb_iir_1ch c5 (.clk(clk),.reset(reset),.band_sel(band_sel),.in_valid(in_valid),.x_in(x5),.out_valid(v5),.y_out(y5));
    fb_iir_1ch c6 (.clk(clk),.reset(reset),.band_sel(band_sel),.in_valid(in_valid),.x_in(x6),.out_valid(v6),.y_out(y6));
    fb_iir_1ch c7 (.clk(clk),.reset(reset),.band_sel(band_sel),.in_valid(in_valid),.x_in(x7),.out_valid(v7),.y_out(y7));
endmodule
