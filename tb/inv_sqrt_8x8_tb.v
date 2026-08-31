`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10.08.2026 23:22:13
// Design Name: 
// Module Name: inv_sqrt_8x8_tb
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

module tb_inv_sqrt_8x8;

    reg clk, reset, start;
    reg signed [31:0] S00,S11,S22,S33,S44,S55,S66,S77;
    reg signed [31:0] S01,S12,S23,S34,S45,S56,S67;

    wire done;
    wire signed [31:0] inv_sqrt0,inv_sqrt1,inv_sqrt2,inv_sqrt3;
    wire signed [31:0] inv_sqrt4,inv_sqrt5,inv_sqrt6,inv_sqrt7;

    inv_sqrt_8x8 dut (
        .clk(clk), .reset(reset), .start(start),
        .S00(S00), .S11(S11), .S22(S22), .S33(S33),
        .S44(S44), .S55(S55), .S66(S66), .S77(S77),
        .S01(S01), .S12(S12), .S23(S23), .S34(S34),
        .S45(S45), .S56(S56), .S67(S67),
        .done(done),
        .inv_sqrt0(inv_sqrt0), .inv_sqrt1(inv_sqrt1),
        .inv_sqrt2(inv_sqrt2), .inv_sqrt3(inv_sqrt3),
        .inv_sqrt4(inv_sqrt4), .inv_sqrt5(inv_sqrt5),
        .inv_sqrt6(inv_sqrt6), .inv_sqrt7(inv_sqrt7)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0; reset = 1; start = 0;
        S00=16; S11=25; S22=36; S33=49;
        S44=64; S55=81; S66=100; S77=121;
        S01=0; S12=0; S23=0; S34=0; S45=0; S56=0; S67=0;

        repeat(20) @(posedge clk);
        reset = 0;
        repeat(10) @(posedge clk);

        $display("=== inv_sqrt_8x8 Test ===");
        start = 1; @(posedge clk); start = 0;

        wait(done);
        $display("inv_sqrt0 = %0d (expected ~8192 for 1/sqrt(16))", inv_sqrt0);
        $display("inv_sqrt1 = %0d (expected ~6554 for 1/sqrt(25))", inv_sqrt1);
        $display("inv_sqrt2 = %0d (expected ~5461 for 1/sqrt(36))", inv_sqrt2);
        $display("=== Test Finished ===");
        $finish;
    end

endmodule
