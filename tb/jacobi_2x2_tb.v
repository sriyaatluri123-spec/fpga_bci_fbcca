`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 10.08.2026 23:03:59
// Design Name: 
// Module Name: jacobi_2x2_tb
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

module tb_jacobi_2x2;

    reg                clk;
    reg                reset;
    reg                start;

    reg  signed [31:0] a, b, c;

    wire               done;
    wire signed [31:0] a_new, c_new;
    wire signed [31:0] cos_theta, sin_theta;

    // DUT
    jacobi_2x2 dut (
        .clk        (clk),
        .reset      (reset),
        .start      (start),
        .a          (a),
        .b          (b),
        .c          (c),
        .done       (done),
        .a_new      (a_new),
        .c_new      (c_new),
        .cos_theta  (cos_theta),
        .sin_theta  (sin_theta)
    );

    always #5 clk = ~clk;

    initial begin
        clk   = 0;
        reset = 1;
        start = 0;
        a = 0; b = 0; c = 0;

        repeat(20) @(posedge clk);
        reset = 0;
        repeat(10) @(posedge clk);

        $display("=============================================");
        $display("         Jacobi 2x2 Rotation Test");
        $display("=============================================");

        //--------------------------------------------------
        // Test 1: Already diagonal matrix
        //--------------------------------------------------
        $display("\nTest 1: Diagonal matrix [4 0; 0 9]");
        a = 32'sd4;
        b = 32'sd0;
        c = 32'sd9;

        start = 1;
        @(posedge clk);
        start = 0;

        wait(done);
        $display("  cos_theta = %0d", cos_theta);
        $display("  sin_theta = %0d", sin_theta);
        $display("  a_new     = %0d", a_new);
        $display("  c_new     = %0d", c_new);

        //--------------------------------------------------
        // Test 2: Non-diagonal matrix
        //--------------------------------------------------
        repeat(20) @(posedge clk);
        $display("\nTest 2: Matrix [5 3; 3 5]");
        a = 32'sd5;
        b = 32'sd3;
        c = 32'sd5;

        start = 1;
        @(posedge clk);
        start = 0;

        wait(done);
        $display("  cos_theta = %0d", cos_theta);
        $display("  sin_theta = %0d", sin_theta);
        $display("  a_new     = %0d", a_new);
        $display("  c_new     = %0d", c_new);

        $display("\n=============================================");
        $display("              TEST FINISHED");
        $display("=============================================");
        $finish;
    end

endmodule
