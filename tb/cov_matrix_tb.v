`timescale 1ns / 1ps
module tb_cov_match;
    reg clk, reset, start, sample_valid;
    reg [10:0] num_samples;
    reg signed [23:0] x0,x1,x2,x3,x4,x5,x6,x7;
    reg signed [15:0] sin_r, cos_r;
    wire done;
    wire signed [31:0] Sxx00, Syy00, Syy01, Syy11, Sxy0_sin, Sxy0_cos;

    cov_matrix dut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .sample_valid(sample_valid),
        .num_samples(num_samples),
        .x0(x0), .x1(x1), .x2(x2), .x3(x3),
        .x4(x4), .x5(x5), .x6(x6), .x7(x7),
        .y_sin(sin_r),
        .y_cos(cos_r),
        .done(done),
        .Sxx00(Sxx00),
        .Syy00(Syy00),
        .Syy01(Syy01),
        .Syy11(Syy11),
        .Sxy0_sin(Sxy0_sin),
        .Sxy0_cos(Sxy0_cos)
    );

    always #5 clk = ~clk;

    reg signed [15:0] s112 [0:15];
    reg signed [15:0] c112 [0:15];
    reg signed [15:0] s104 [0:15];
    reg signed [15:0] c104 [0:15];
    integer k;
    integer match_sxy, miss_sxy;

    initial begin
        s112[ 0]=    0; c112[ 0]=32767;
        s112[ 1]= 9106; c112[ 1]=31476;
        s112[ 2]=17684; c112[ 2]=27600;
        s112[ 3]=24966; c112[ 3]=21235;
        s112[ 4]=30316; c112[ 4]=12400;
        s112[ 5]=32727; c112[ 5]= 1610;
        s112[ 6]=31880; c112[ 6]=-9240;
        s112[ 7]=27880; c112[ 7]=-19400;
        s112[ 8]=21200; c112[ 8]=-25000;
        s112[ 9]=12400; c112[ 9]=-30316;
        s112[10]= 1610; c112[10]=-32727;
        s112[11]=-9240; c112[11]=-31880;
        s112[12]=-19400; c112[12]=-27880;
        s112[13]=-25000; c112[13]=-21200;
        s112[14]=-30316; c112[14]=-12400;
        s112[15]=-32727; c112[15]= -1610;

        s104[ 0]=    0; c104[ 0]=32767;
        s104[ 1]= 8472; c104[ 1]=31650;
        s104[ 2]=16500; c104[ 2]=28300;
        s104[ 3]=23500; c104[ 3]=22800;
        s104[ 4]=29000; c104[ 4]=15200;
        s104[ 5]=32500; c104[ 5]=  6400;
        s104[ 6]=32600; c104[ 6]= -2800;
        s104[ 7]=29200; c104[ 7]=-11800;
        s104[ 8]=23800; c104[ 8]=-20000;
        s104[ 9]=16800; c104[ 9]=-26800;
        s104[10]= 8800; c104[10]=-31500;
        s104[11]=    0; c104[11]=-32767;
        s104[12]=-8800; c104[12]=-31500;
        s104[13]=-16800; c104[13]=-26800;
        s104[14]=-23800; c104[14]=-20000;
        s104[15]=-29200; c104[15]=-11800;
    end

    task feed;
        input integer miss;
        begin
            start = 1; @(posedge clk); start = 0;
            for (k=0; k<16; k=k+1) begin
                if (miss==0) begin
                    x0 = {{8{s112[k][15]}}, s112[k]};
                    sin_r = s112[k];
                    cos_r = c112[k];
                end else begin
                    x0 = {{8{s104[k][15]}}, s104[k]};
                    sin_r = s112[k];
                    cos_r = c112[k];
                end
                x1=x0; x2=x0; x3=x0; x4=x0; x5=x0; x6=x0; x7=x0;
                sample_valid = 1;
                @(posedge clk);
                sample_valid = 0;
            end
            if (done !== 1'b1)
                wait (done == 1'b1);
            @(posedge clk);
        end
    endtask

    initial begin
        clk=0; reset=1; start=0; sample_valid=0;
        num_samples = 11'd16;
        x0=0;x1=0;x2=0;x3=0;x4=0;x5=0;x6=0;x7=0;
        sin_r=0; cos_r=0;
        repeat(10) @(posedge clk);
        reset=0;
        repeat(5) @(posedge clk);

        $display("=== MATCH 11.2 vs 11.2 ===");
        feed(0);
        match_sxy = (Sxy0_sin<0?-Sxy0_sin:Sxy0_sin) + (Sxy0_cos<0?-Sxy0_cos:Sxy0_cos);
        $display("Sxy0_sin=%0d Sxy0_cos=%0d |Sxy|=%0d", Sxy0_sin, Sxy0_cos, match_sxy);

        reset=1; @(posedge clk); reset=0; repeat(3) @(posedge clk);

        $display("=== MISS 10.4 vs 11.2 ===");
        feed(1);
        miss_sxy = (Sxy0_sin<0?-Sxy0_sin:Sxy0_sin) + (Sxy0_cos<0?-Sxy0_cos:Sxy0_cos);
        $display("Sxy0_sin=%0d Sxy0_cos=%0d |Sxy|=%0d", Sxy0_sin, Sxy0_cos, miss_sxy);

        if (match_sxy > miss_sxy) $display(">>> COV MATCH>MISS PASS");
        else                     $display(">>> COV MATCH>MISS FAIL");
        #50 $finish;
    end
endmodule