`timescale 1ns/1ps

module uart_tx_tb;

reg clk;
reg reset;
reg start_bit;
reg [7:0]tx_data;

wire tx;
wire tx_busy;
wire tx_done;

uart_tx dut(
.tx_data(tx_data),
.clk(clk),
.reset(reset),
.start_bit(start_bit),
.tx(tx),
.tx_busy(tx_busy),
.tx_done(tx_done)
);

always #5 clk=~clk;

task send_byte;
input [7:0]data;
begin
@(posedge clk);
tx_data<=data;
start_bit<=1'b1;

@(posedge clk);
start_bit<=1'b0;

wait(tx_done);

@(posedge clk);
end
endtask

initial
begin
clk=0;
reset=1;
start_bit=0;
tx_data=8'h00;

#50;
reset=0;

send_byte(8'hA5);

#10000;

send_byte(8'h3C);

#10000;

send_byte(8'hFF);

#10000;

send_byte(8'h00);

#10000;

send_byte(8'h96);

#20000;

$finish;
end

endmodule