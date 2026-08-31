`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 06.08.2026 00:33:06
// Design Name: 
// Module Name: baud_gen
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


module uart_baud_gen#
(
parameter CLK_FREQ=100000000,
parameter BAUD_RATE=115200
)
(
input clk,
input reset,
output reg baud_tick
);

localparam integer BAUD_COUNT=CLK_FREQ/BAUD_RATE;

reg[9:0]count;

always@(posedge clk)
begin
if(reset)
begin
count<=0;
baud_tick<=0;
end
else
begin
if(count==BAUD_COUNT-1)
begin
count<=0;
baud_tick<=1;
end
else
begin
count<=count+1;
baud_tick<=0;
end
end
end

endmodule