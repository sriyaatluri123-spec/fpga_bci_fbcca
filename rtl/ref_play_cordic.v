`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 24.08.2026 21:40:33
// Design Name: 
// Module Name: ref_play_cordic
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
module ref_play_cordic (
    input  wire        clk,
    input  wire        reset,
    input  wire        start_sample,
    input  wire [5:0]  target_idx,
    input  wire [10:0] time_idx,
    output reg         ready,
    output signed [15:0] sin_h1, cos_h1,
    output signed [15:0] sin_h2, cos_h2,
    output signed [15:0] sin_h3, cos_h3,
    output signed [15:0] sin_h4, cos_h4,
    output signed [15:0] sin_h5, cos_h5
);
    wire [15:0] freq_q88, phase_q412;
    ref_rom u_rom (.target_idx(target_idx), .freq_out(freq_q88), .phase_out(phase_q412));
    wire [31:0] step32 = (freq_q88 * 32'd128) / 32'd125;
    wire [15:0] step   = step32[15:0];
    wire [31:0] ph32   = (phase_q412 * 32'd41722) >> 14;
    wire [15:0] ph_ang = ph32[15:0];
    wire [15:0] a1 = ph_ang + time_idx * step;
    wire [15:0] a2 = ph_ang + time_idx * step * 16'd2;
    wire [15:0] a3 = ph_ang + time_idx * step * 16'd3;
    wire [15:0] a4 = ph_ang + time_idx * step * 16'd4;
    wire [15:0] a5 = ph_ang + time_idx * step * 16'd5;
    wire d1,d2,d3,d4,d5;
    wire b1,b2,b3,b4,b5;
    cordic c1(.clk(clk),.reset(reset),.start(start_sample),.angle_in(a1),
              .sin_out(sin_h1),.cos_out(cos_h1),.busy(b1),.done(d1));
    cordic c2(.clk(clk),.reset(reset),.start(start_sample),.angle_in(a2),
              .sin_out(sin_h2),.cos_out(cos_h2),.busy(b2),.done(d2));
    cordic c3(.clk(clk),.reset(reset),.start(start_sample),.angle_in(a3),
              .sin_out(sin_h3),.cos_out(cos_h3),.busy(b3),.done(d3));
    cordic c4(.clk(clk),.reset(reset),.start(start_sample),.angle_in(a4),
              .sin_out(sin_h4),.cos_out(cos_h4),.busy(b4),.done(d4));
    cordic c5(.clk(clk),.reset(reset),.start(start_sample),.angle_in(a5),
              .sin_out(sin_h5),.cos_out(cos_h5),.busy(b5),.done(d5));
    always @(posedge clk) begin
        if (reset) ready <= 0;
        else if (start_sample) ready <= 0;
        else if (d1&d2&d3&d4&d5) ready <= 1;
        else ready <= 0;
    end
endmodule
