`timescale 1ns / 1ps
module tb_fbcca_combine;
    reg clk, reset, start, rho_valid;
    reg [2:0] band_idx;
    reg signed [31:0] rho_m;
    wire signed [31:0] rho_fb;
    wire done;
    fbcca_combine dut (
        .clk(clk), .reset(reset), .start(start),
        .rho_valid(rho_valid), .band_idx(band_idx), .rho_m(rho_m),
        .rho_fb(rho_fb), .done(done)
    );
    always #5 clk = ~clk;
    integer i;
    initial begin
        clk=0; reset=1; start=0; rho_valid=0; band_idx=0; rho_m=0;
        repeat(8) @(posedge clk); reset=0;
        $display("=============================================");
        $display(" fbcca_combine TEST");
        $display("=============================================");
        @(negedge clk); start=1;
        @(negedge clk); start=0;
        for (i=0; i<5; i=i+1) begin
            @(negedge clk);
            band_idx = i[2:0];
            rho_m    = 32'sd10;
            rho_valid= 1;
            @(negedge clk);
            rho_valid= 0;
        end
        wait (done == 1);
        @(posedge clk);
        $display("rho_fb = %0d  (expected 24)", rho_fb);
        if (rho_fb==32'sd24)
            $display(">>> PASS <<<");
        else
            $display(">>> FAIL <<<");
        $display("=============================================");
        #20 $finish;
    end
endmodule