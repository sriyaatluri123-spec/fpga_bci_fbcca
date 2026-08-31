`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 09.08.2026 17:49:10
// Design Name: 
// Module Name: window_manager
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

module window_manager (
    input  wire         clk,
    input  wire         reset,

    // From Trial Buffer
    input  wire         trial_full,
    input  wire [10:0]  max_samples,

    // Read interface to Trial Buffer
    output reg  [10:0]  read_addr,
    input  wire [23:0]  read_ch0,
    input  wire [23:0]  read_ch1,
    input  wire [23:0]  read_ch2,
    input  wire [23:0]  read_ch3,
    input  wire [23:0]  read_ch4,
    input  wire [23:0]  read_ch5,
    input  wire [23:0]  read_ch6,
    input  wire [23:0]  read_ch7,

    // Control
    input  wire         start_window,

    // Output to CCA
    output reg  [23:0]  out_ch0,
    output reg  [23:0]  out_ch1,
    output reg  [23:0]  out_ch2,
    output reg  [23:0]  out_ch3,
    output reg  [23:0]  out_ch4,
    output reg  [23:0]  out_ch5,
    output reg  [23:0]  out_ch6,
    output reg  [23:0]  out_ch7,
    output reg          data_valid,
    output reg          window_done
);

    localparam IDLE    = 2'd0;
    localparam RUNNING = 2'd1;
    localparam DONE    = 2'd2;

    reg [1:0]  state;
    reg [10:0] addr_cnt;

    always @(posedge clk) begin
        if (reset) begin
            state       <= IDLE;
            addr_cnt    <= 11'd0;
            read_addr   <= 11'd0;
            data_valid  <= 1'b0;
            window_done <= 1'b0;

            out_ch0 <= 0; out_ch1 <= 0; out_ch2 <= 0; out_ch3 <= 0;
            out_ch4 <= 0; out_ch5 <= 0; out_ch6 <= 0; out_ch7 <= 0;
        end
        else begin
            data_valid  <= 1'b0;
            window_done <= 1'b0;

            case (state)

                IDLE: begin
                    addr_cnt  <= 11'd0;
                    read_addr <= 11'd0;

                    if (start_window && trial_full) begin
                        state     <= RUNNING;
                        read_addr <= 11'd0;
                        addr_cnt  <= 11'd0;
                    end
                end

                RUNNING: begin
                    // Output current data
                    out_ch0 <= read_ch0;
                    out_ch1 <= read_ch1;
                    out_ch2 <= read_ch2;
                    out_ch3 <= read_ch3;
                    out_ch4 <= read_ch4;
                    out_ch5 <= read_ch5;
                    out_ch6 <= read_ch6;
                    out_ch7 <= read_ch7;
                    data_valid <= 1'b1;

                    if (addr_cnt >= max_samples - 1) begin
                        window_done <= 1'b1;
                        state       <= DONE;
                    end
                    else begin
                        addr_cnt  <= addr_cnt + 1'b1;
                        read_addr <= addr_cnt + 1'b1;
                    end
                end

                DONE: begin
                    state <= IDLE;
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule