`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 23.08.2026 22:26:56
// Design Name: 
// Module Name: tb_iir_biquad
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
module tb_iir_biquad;
    reg clk, reset, in_valid;
    reg signed [23:0] x_in, b0, b1, b2, a1, a2;
    wire out_valid;
    wire signed [23:0] y_out;
    iir_biquad dut (
        .clk(clk), .reset(reset), .in_valid(in_valid),
        .x_in(x_in), .b0(b0), .b1(b1), .b2(b2), .a1(a1), .a2(a2),
        .out_valid(out_valid), .y_out(y_out)
    );
    always #5 clk = ~clk;
    integer i, pass;
    initial begin
        clk=0; reset=1; in_valid=0; x_in=0;
        b0=0; b1=0; b2=0; a1=0; a2=0; pass=1;
        repeat(8) @(posedge clk);
        reset=0;
        $display("=============================================");
        $display(" iir_biquad TEST");
        $display("=============================================");

        // TEST 1: y = x  (b0=1, rest 0)
        b0 = 24'sd1048576; b1=0; b2=0; a1=0; a2=0;
        @(negedge clk);
        x_in = 24'sd1000; in_valid = 1;
        @(negedge clk); in_valid = 0;
        @(posedge clk);
        if (out_valid && y_out==24'sd1000)
            $display("TEST1 PASS  y=%0d (exp 1000)", y_out);
        else begin
            $display("TEST1 FAIL  y=%0d valid=%0d", y_out, out_valid);
            pass=0;
        end

        // TEST 2: three samples through identity
        reset=1; repeat(4) @(posedge clk); reset=0;
        b0=24'sd1048576; b1=0; b2=0; a1=0; a2=0;
        for (i=0; i<3; i=i+1) begin
            @(negedge clk);
            x_in = 24'sd10 * (i+1); in_valid=1;
            @(negedge clk); in_valid=0;
            @(posedge clk);
            $display("TEST2 sample %0d: x=%0d y=%0d", i, 10*(i+1), y_out);
            if (y_out !== 24'sd10*(i+1)) pass=0;
        end

        // TEST 3: y = 0.5*x  (b0 = 0.5)
        reset=1; repeat(4) @(posedge clk); reset=0;
        b0=24'sd524288; b1=0; b2=0; a1=0; a2=0;
        @(negedge clk); x_in=24'sd2000; in_valid=1;
        @(negedge clk); in_valid=0;
        @(posedge clk);
        $display("TEST3 y=%0d (exp 1000)", y_out);
        if (y_out < 24'sd990 || y_out > 24'sd1010) pass=0;

        if (pass) $display(">>> ALL BQUAD TESTS PASSED <<<");
        else     $display(">>> SOME TESTS FAILED <<<");
        $display("=============================================");
        #20 $finish;
    end
endmodule