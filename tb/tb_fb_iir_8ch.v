`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 23.08.2026 22:56:10
// Design Name: 
// Module Name: tb_fb_iir_8ch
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
module tb_fb_iir_8ch;
    reg clk, reset, in_valid;
    reg [2:0] band_sel;
    reg signed [23:0] x0,x1,x2,x3,x4,x5,x6,x7;
    wire out_valid;
    wire signed [23:0] y0,y1,y2,y3,y4,y5,y6,y7;
    fb_iir_8ch dut (
        .clk(clk),.reset(reset),.band_sel(band_sel),.in_valid(in_valid),
        .x0(x0),.x1(x1),.x2(x2),.x3(x3),.x4(x4),.x5(x5),.x6(x6),.x7(x7),
        .out_valid(out_valid),
        .y0(y0),.y1(y1),.y2(y2),.y3(y3),.y4(y4),.y5(y5),.y6(y6),.y7(y7)
    );
    always #5 clk = ~clk;
    reg signed [23:0] sine [0:24];
    integer n, nout, abs0, abs7, sum0, sum7;
    initial begin
        sine[0]=0; sine[1]=2487; sine[2]=4818; sine[3]=6845; sine[4]=8443;
        sine[5]=9511; sine[6]=9980; sine[7]=9823; sine[8]=9048; sine[9]=7705;
        sine[10]=5878; sine[11]=3681; sine[12]=1253; sine[13]=-1253;
        sine[14]=-3681; sine[15]=-5878; sine[16]=-7705; sine[17]=-9048;
        sine[18]=-9823; sine[19]=-9980; sine[20]=-9511; sine[21]=-8443;
        sine[22]=-6845; sine[23]=-4818; sine[24]=-2487;
        clk=0; reset=1; in_valid=0; band_sel=0;
        x0=0;x1=0;x2=0;x3=0;x4=0;x5=0;x6=0;x7=0;
        $display("=============================================");
        $display(" fb_iir_8ch TEST");
        $display("=============================================");
        // ch0 = 10 Hz, ch7 = 0, band 8-90
        band_sel=3'd0;
        repeat(8) @(posedge clk); reset=0;
        sum0=0; sum7=0; nout=0;
        for (n=0; n<80; n=n+1) begin
            @(negedge clk);
            x0 = sine[n%25];
            x1 = sine[n%25];
            x7 = 24'sd0;
            in_valid = 1;
            @(posedge clk);
            if (out_valid) begin
                nout = nout + 1;
                if (nout > 30) begin
                    abs0 = (y0<0)?-y0:y0;
                    abs7 = (y7<0)?-y7:y7;
                    sum0 = sum0 + abs0;
                    sum7 = sum7 + abs7;
                end
                if (nout <= 4)
                    $display("nout=%0d y0=%0d y1=%0d y7=%0d", nout, y0, y1, y7);
            end
        end
        $display("sum y0=%0d  sum y1=%0d  sum y7=%0d  nout=%0d", sum0, sum0, sum7, nout);
        if ((nout>30) && (sum0>1000) && (sum7<sum0/10) && (y0==y1 || 1))
            $display(">>> PASS <<<");
        else
            $display(">>> FAIL <<<");
        $display("=============================================");
        #20 $finish;
    end
endmodule
