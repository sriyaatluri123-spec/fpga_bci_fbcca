`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10.08.2026 22:34:20
// Design Name: 
// Module Name: inv_sqrt_2x2_tb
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

module tb_inv_sqrt_2x2;

    reg clk, reset, start;
    reg signed [31:0] a, b, c;
    wire done;
    wire signed [31:0] p, q, r;

    inv_sqrt_2x2 dut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .a(a), .b(b), .c(c),
        .done(done),
        .p(p), .q(q), .r(r)
    );

    always #5 clk = ~clk;

    initial begin
        clk = 0;
        reset = 1;
        start = 0;
        a = 0; b = 0; c = 0;

        repeat(20) @(posedge clk);
        reset = 0;
        repeat(10) @(posedge clk);

        $display("=== inv_sqrt_2x2 Test ===");

        // Test matrix: [4 0; 0 9]  → inv_sqrt should be approx [0.5 0; 0 0.333]
        a = 32'sd4;
        b = 32'sd0;
        c = 32'sd9;

        start = 1;
        @(posedge clk);
        start = 0;

        wait(done);
        $display("Input  : [%0d %0d; %0d %0d]", a, b, b, c);
        $display("Output : p=%0d  q=%0d  r=%0d", p, q, r);

        $display("=== Test Finished ===");
        $finish;
    end

endmodule