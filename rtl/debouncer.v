`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 22.08.2026 16:42:02
// Design Name: 
// Module Name: debouncer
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
module debounce (
    input  wire clk,
    input  wire reset,
    input  wire noisy,
    output reg  clean
);
    localparam N = 21;
    reg [1:0] sync;
    reg [N-1:0] cnt;
    always @(posedge clk) begin
        if (reset) begin
            sync  <= 2'b00;
            cnt   <= {N{1'b0}};
            clean <= 1'b0;
        end else begin
            sync <= {sync[0], noisy};
            if (sync[1] == clean)
                cnt <= {N{1'b0}};
            else if (cnt == {N{1'b1}})
                clean <= sync[1];
            else
                cnt <= cnt + 1'b1;
        end
    end
endmodule

`timescale 1ns / 1ps
module one_pulse (
    input  wire clk,
    input  wire reset,
    input  wire level,
    output reg  pulse
);
    reg level_d;
    always @(posedge clk) begin
        if (reset) begin
            level_d <= 1'b0;
            pulse   <= 1'b0;
        end else begin
            level_d <= level;
            pulse   <= level & ~level_d;
        end
    end
endmodule

`timescale 1ns / 1ps
module seg_decoder (
    input  wire [4:0] code,
    output reg  [6:0] pat
);
    always @(*) begin
        case (code)
            5'd0:  pat = 7'b1000000;
            5'd1:  pat = 7'b1111001;
            5'd2:  pat = 7'b0100100;
            5'd3:  pat = 7'b0110000;
            5'd4:  pat = 7'b0011001;
            5'd5:  pat = 7'b0010010;
            5'd6:  pat = 7'b0000010;
            5'd7:  pat = 7'b1111000;
            5'd8:  pat = 7'b0000000;
            5'd9:  pat = 7'b0010000;
            5'd10: pat = 7'b0010010; // S
            5'd11: pat = 7'b0000011; // b
            5'd12: pat = 7'b0000111; // t
            5'd13: pat = 7'b0010001; // y (seconds)
            5'd14: pat = 7'b1111111; // blank
            5'd15: pat = 7'b0111111; // dash
            default: pat = 7'b1111111;
        endcase
    end
endmodule

`timescale 1ns / 1ps
module seven_seg (
    input  wire       clk,
    input  wire       reset,
    input  wire [4:0] d3, d2, d1, d0,
    output reg  [6:0] seg,
    output reg  [3:0] an
);
    reg [16:0] div;
    reg [1:0]  sel;
    wire [4:0] code;
    wire [6:0] pat;

    always @(posedge clk) begin
        if (reset) begin
            div <= 0;
            sel <= 0;
        end else begin
            div <= div + 1;
            if (div == 17'd99999) begin
                div <= 0;
                sel <= sel + 1;
            end
        end
    end

    assign code = (sel==0) ? d0 : (sel==1) ? d1 : (sel==2) ? d2 : d3;
    seg_decoder u_dec (.code(code), .pat(pat));

    always @(posedge clk) begin
        if (reset) begin
            seg <= 7'b1111111;
            an  <= 4'b1111;
        end else begin
            seg <= pat;
            case (sel)
                2'd0: an <= 4'b1110;
                2'd1: an <= 4'b1101;
                2'd2: an <= 4'b1011;
                2'd3: an <= 4'b0111;
            endcase
        end
    end
endmodule


`timescale 1ns / 1ps
module host_ui (
    input  wire        clk,
    input  wire        reset,
    input  wire [5:0]  sw_val,
    input  wire        btn_u, btn_l, btn_r, btn_d, btn_c,
    output reg  [5:0]  subject,
    output reg  [2:0]  block,
    output reg  [5:0]  true_target,
    output reg  [2:0]  window_s,
    output wire [10:0] num_samples,
    output wire        go,
    output reg  [1:0]  view_mode
);
    wire u_clean, l_clean, r_clean, d_clean, c_clean;
    wire u_p, l_p, r_p, d_p;

    debounce du (.clk(clk), .reset(reset), .noisy(btn_u), .clean(u_clean));
    debounce dl (.clk(clk), .reset(reset), .noisy(btn_l), .clean(l_clean));
    debounce dr (.clk(clk), .reset(reset), .noisy(btn_r), .clean(r_clean));
    debounce dd (.clk(clk), .reset(reset), .noisy(btn_d), .clean(d_clean));
    debounce dc (.clk(clk), .reset(reset), .noisy(btn_c), .clean(c_clean));

    one_pulse pu (.clk(clk), .reset(reset), .level(u_clean), .pulse(u_p));
    one_pulse pl (.clk(clk), .reset(reset), .level(l_clean), .pulse(l_p));
    one_pulse pr (.clk(clk), .reset(reset), .level(r_clean), .pulse(r_p));
    one_pulse pd (.clk(clk), .reset(reset), .level(d_clean), .pulse(d_p));
    one_pulse pc (.clk(clk), .reset(reset), .level(c_clean), .pulse(go));

    always @(posedge clk) begin
        if (reset) begin
            subject <= 1; block <= 1; true_target <= 1; window_s <= 1; view_mode <= 0;
        end else begin
            if (u_p) begin
                view_mode <= 0;
                if (sw_val==0) subject <= 1;
                else if (sw_val>35) subject <= 35;
                else subject <= sw_val;
            end
            if (l_p) begin
                view_mode <= 1;
                if (sw_val==0) block <= 1;
                else if (sw_val>6) block <= 6;
                else block <= sw_val[2:0];
            end
            if (r_p) begin
                view_mode <= 2;
                if (sw_val==0) true_target <= 1;
                else if (sw_val>40) true_target <= 40;
                else true_target <= sw_val;
            end
            if (d_p) begin
                view_mode <= 3;
                if (sw_val==0) window_s <= 1;
                else if (sw_val>6) window_s <= 6;
                else window_s <= sw_val[2:0];
            end
        end
    end
    assign num_samples = window_s * 11'd250;
endmodule

`timescale 1ns / 1ps
module ui_display (
    input  wire [5:0] subject,
    input  wire [2:0] block,
    input  wire [5:0] true_target,
    input  wire [2:0] window_s,
    input  wire [1:0] view_mode,
    output reg  [4:0] d3, d2, d1, d0
);
    wire [6:0] s_bin = {1'b0, subject};
    wire [6:0] t_bin = {1'b0, true_target};
    always @(*) begin
        case (view_mode)
            2'd0: begin d3=5'd10; d2={1'b0,s_bin/10}; d1={1'b0,s_bin%10}; d0=5'd14; end
            2'd1: begin d3=5'd11; d2=5'd14; d1=5'd0; d0={2'b00,block}; end
            2'd2: begin d3=5'd12; d2={1'b0,t_bin/10}; d1={1'b0,t_bin%10}; d0=5'd14; end
            default: begin d3=5'd13; d2=5'd14; d1=5'd0; d0={2'b00,window_s}; end
        endcase
    end
endmodule
