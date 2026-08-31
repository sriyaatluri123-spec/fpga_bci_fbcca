`timescale 1ns/1ps

module uart_rx_tb;

reg clk;
reg reset;
reg in;

wire [7:0] rx_data;
wire rx_done;
wire rx_valid;

uart_rx dut(
    .in(in),
    .clk(clk),
    .reset(reset),
    .rx_data(rx_data),
    .rx_done(rx_done),
    .rx_valid(rx_valid)
);

always #5 clk = ~clk;

//--------------------------------------------
// Hold input for one UART bit (868 clocks)
//--------------------------------------------
task hold_bit;
input value;
integer i;
begin
    in = value;
    for(i=0;i<868;i=i+1)
        @(posedge clk);
end
endtask

//--------------------------------------------
// Send one UART frame
//--------------------------------------------
task send_byte;
input [7:0] data;
begin

    // Idle
    hold_bit(1'b1);

    // Start bit
    hold_bit(1'b0);

    // Data bits (LSB first)
    hold_bit(data[0]);
    hold_bit(data[1]);
    hold_bit(data[2]);
    hold_bit(data[3]);
    hold_bit(data[4]);
    hold_bit(data[5]);
    hold_bit(data[6]);
    hold_bit(data[7]);

    // Stop bit
    hold_bit(1'b1);

end
endtask

initial
begin

    clk = 0;
    reset = 1;
    in = 1;

    repeat(10) @(posedge clk);

    reset = 0;

    send_byte(8'hA5);

    wait(rx_done);

    if(rx_data == 8'hA5)
        $display("PASS  Received = %h", rx_data);
    else
        $display("FAIL  Received = %h", rx_data);

    repeat(500) @(posedge clk);

    $finish;

end

endmodule