`timescale 1ns / 1ps
module tb_fb_iir_1ch;
    reg clk, reset, in_valid;
    reg [2:0] band_sel;
    reg signed [23:0] x_in;
    wire out_valid;
    wire signed [23:0] y_out;
    fb_iir_1ch dut (
        .clk(clk), .reset(reset), .band_sel(band_sel),
        .in_valid(in_valid), .x_in(x_in),
        .out_valid(out_valid), .y_out(y_out)
    );
    always #5 clk = ~clk;
    reg signed [23:0] sine [0:24];
    integer n, absy, sum1, sum5, nout;
    task run_band;
        input [2:0] bsel;
        output integer sum;
        begin
            band_sel = bsel;
            reset = 1; in_valid = 0; x_in = 0;
            repeat(8) @(posedge clk);
            reset = 0;
            sum = 0; nout = 0;
            for (n = 0; n < 80; n = n + 1) begin
                @(negedge clk);
                x_in = sine[n % 25];
                in_valid = 1;
                @(posedge clk);
                if (out_valid) begin
                    nout = nout + 1;
                    if (nout > 30) begin
                        absy = (y_out < 0) ? -y_out : y_out;
                        sum = sum + absy;
                    end
                    if (nout <= 6)
                        $display("  band=%0d nout=%0d y=%0d", bsel, nout, y_out);
                end
            end
            @(negedge clk); in_valid = 0;
            $display("band %0d  valid_count=%0d  abs-sum=%0d", bsel, nout, sum);
        end
    endtask
    initial begin
        sine[0]=0;      sine[1]=2487;   sine[2]=4818;   sine[3]=6845;
        sine[4]=8443;   sine[5]=9511;   sine[6]=9980;   sine[7]=9823;
        sine[8]=9048;   sine[9]=7705;   sine[10]=5878;  sine[11]=3681;
        sine[12]=1253;  sine[13]=-1253; sine[14]=-3681; sine[15]=-5878;
        sine[16]=-7705; sine[17]=-9048; sine[18]=-9823; sine[19]=-9980;
        sine[20]=-9511; sine[21]=-8443; sine[22]=-6845; sine[23]=-4818;
        sine[24]=-2487;
        clk = 0; reset = 1; in_valid = 0; x_in = 0; band_sel = 0;
        $display("=============================================");
        $display(" fb_iir_1ch  10 Hz @ 250 Hz");
        $display("=============================================");
        run_band(3'd0, sum1);
        run_band(3'd4, sum5);
        $display("Band0 (8-90)  abs-sum = %0d", sum1);
        $display("Band4 (40-90) abs-sum = %0d", sum5);
        if ((sum1 > 0) && (sum1 > (sum5 * 3)))
            $display(">>> PASS  10 Hz survives band0, rejected by band4 <<<");
        else
            $display(">>> FAIL <<<");
        $display("=============================================");
        #20 $finish;
    end
endmodule