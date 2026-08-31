module uart_tx(input [7:0]tx_data,input clk,input reset ,input start_bit,output reg tx,output reg tx_busy,output reg tx_done);
reg[7:0] tx_in;
reg [1:0]state;
reg[9:0]baud_count;
reg [3:0]num;
parameter idle=2'd0,
          start=2'd1,
          data=2'd2,
          stop=2'd3;
always@(posedge clk)begin
if(reset)begin
tx_in<=0;
tx<=1;
tx_busy<=0;
baud_count<=1;
num<=3'd0;
state<=idle;
tx_done<=0;
end
else begin 
if(tx_busy==0)begin
tx_in<=tx_data;
end
case(state)
idle:
begin
num<=0;
tx_done<=0;
if(start_bit)begin
state<=start;
baud_count<=1;
tx_busy<=1'd1;
tx<=1;
end
end
start:begin
if(baud_count<868)begin
tx<=0;

tx_done<=0;
baud_count<=baud_count+1;
end
else begin
state<=data;
baud_count<=1'd1;
end
end
data:
begin

tx<=tx_in[0];
if(baud_count<868)begin
baud_count<=baud_count+1;
end
else begin
baud_count<=1;
if(num<4'd7)begin
tx_in<=tx_in>>1;
state<=data;
num<=num+1;
end
else begin
state<=stop;
baud_count<=1;
end
end
end
stop:
begin
tx<=1'b1;
if(baud_count<868)begin
baud_count<=baud_count+1;
end
else begin
state<=idle;
tx_done<=1;
tx_busy<=0;
end
end
default:state<=idle;
endcase

end
end
endmodule