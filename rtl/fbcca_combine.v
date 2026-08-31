`timescale 1ns / 1ps
module fbcca_combine (
    input  wire               clk,
    input  wire               reset,
    input  wire               start,
    input  wire               rho_valid,
    input  wire         [2:0] band_idx,
    input  wire signed [31:0] rho_m,
    output reg  signed [31:0] rho_fb,
    output reg                done
);
    reg signed [31:0] acc;
    reg [2:0] cnt;
    reg signed [31:0] w, addend;
    always @(*) begin
        case (band_idx)
            3'd0: w = 32'sd256;
            3'd1: w = 32'sd142;
            3'd2: w = 32'sd98;
            3'd3: w = 32'sd75;
            default: w = 32'sd61;
        endcase
        addend = w * rho_m;
    end
    always @(posedge clk) begin
        if (reset) begin
            acc <= 0; cnt <= 0; rho_fb <= 0; done <= 0;
        end else begin
            done <= 0;
            if (start) begin
                acc <= 0; cnt <= 0; rho_fb <= 0;
            end else if (rho_valid) begin
                $display("[%0t] COMBINE add band=%0d w=%0d rho=%0d addend=%0d acc_in=%0d",
                         $time, band_idx, w, rho_m, addend, acc);
                if (cnt == 3'd4) begin
                    rho_fb <= (acc + addend) >>> 8;
                    acc    <= acc + addend;
                    cnt    <= cnt + 1'b1;
                    done   <= 1'b1;
                end else begin
                    acc <= acc + addend;
                    cnt <= cnt + 1'b1;
                end
            end
        end
    end
endmodule