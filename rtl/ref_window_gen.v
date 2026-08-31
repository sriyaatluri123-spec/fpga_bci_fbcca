`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11.08.2026 02:24:27
// Design Name: 
// Module Name: ref_window_gen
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

module ref_window_gen (
    input  wire                clk,
    input  wire                reset,
    input  wire                start,

    input  wire [5:0]          target_idx,
    input  wire [10:0]         num_samples,

    output reg                 done,

    // Read interface (for later use by CCA)
    input  wire [10:0]         rd_addr,
    output reg  signed [15:0]  rd_sin_h1, rd_cos_h1,
    output reg  signed [15:0]  rd_sin_h2, rd_cos_h2,
    output reg  signed [15:0]  rd_sin_h3, rd_cos_h3,
    output reg  signed [15:0]  rd_sin_h4, rd_cos_h4,
    output reg  signed [15:0]  rd_sin_h5, rd_cos_h5
);

    //--------------------------------------------------
    // Memory for one target (10 × 2048 × 16-bit)
    //--------------------------------------------------
    (* ram_style = "block" *) reg signed [15:0] mem_sin_h1 [0:2047];
    (* ram_style = "block" *) reg signed [15:0] mem_cos_h1 [0:2047];
    (* ram_style = "block" *) reg signed [15:0] mem_sin_h2 [0:2047];
    (* ram_style = "block" *) reg signed [15:0] mem_cos_h2 [0:2047];
    (* ram_style = "block" *) reg signed [15:0] mem_sin_h3 [0:2047];
    (* ram_style = "block" *) reg signed [15:0] mem_cos_h3 [0:2047];
    (* ram_style = "block" *) reg signed [15:0] mem_sin_h4 [0:2047];
    (* ram_style = "block" *) reg signed [15:0] mem_cos_h4 [0:2047];
    (* ram_style = "block" *) reg signed [15:0] mem_sin_h5 [0:2047];
    (* ram_style = "block" *) reg signed [15:0] mem_cos_h5 [0:2047];

    //--------------------------------------------------
    // Instance of your existing ref_signal_gen
    //--------------------------------------------------
    reg         gen_start;
    reg  [10:0] time_index;
    wire signed [15:0] sin_h1, cos_h1, sin_h2, cos_h2, sin_h3, cos_h3;
    wire signed [15:0] sin_h4, cos_h4, sin_h5, cos_h5;
    wire        gen_done;

    ref_signal_gen u_ref_gen (
        .clk(clk),
        .reset(reset),
        .start(gen_start),
        .target_idx(target_idx),
        .time_index(time_index),
        .sin_h1(sin_h1), .cos_h1(cos_h1),
        .sin_h2(sin_h2), .cos_h2(cos_h2),
        .sin_h3(sin_h3), .cos_h3(cos_h3),
        .sin_h4(sin_h4), .cos_h4(cos_h4),
        .sin_h5(sin_h5), .cos_h5(cos_h5),
        .done(gen_done)
    );

    //--------------------------------------------------
    // State machine to fill the memories
    //--------------------------------------------------
    localparam IDLE    = 2'd0;
    localparam GEN     = 2'd1;
    localparam STORE   = 2'd2;
    localparam FINISH  = 2'd3;

    reg [1:0]  state;
    reg [10:0] idx;

    always @(posedge clk) begin
        if (reset) begin
            state     <= IDLE;
            gen_start <= 0;
            time_index<= 0;
            idx       <= 0;
            done      <= 0;
        end
        else begin
            gen_start <= 0;
            done      <= 0;

            case (state)
                IDLE: begin
                    if (start) begin
                        $display("[%0t] ref_window_gen: Starting for target %0d", $time, target_idx);
                        idx        <= 0;
                        time_index <= 0;
                        gen_start  <= 1;
                        state      <= GEN;
                    end
                end

                GEN: begin
                    if (gen_done) begin
                        // Store the generated values
                        mem_sin_h1[idx] <= sin_h1;
                        mem_cos_h1[idx] <= cos_h1;
                        mem_sin_h2[idx] <= sin_h2;
                        mem_cos_h2[idx] <= cos_h2;
                        mem_sin_h3[idx] <= sin_h3;
                        mem_cos_h3[idx] <= cos_h3;
                        mem_sin_h4[idx] <= sin_h4;
                        mem_cos_h4[idx] <= cos_h4;
                        mem_sin_h5[idx] <= sin_h5;
                        mem_cos_h5[idx] <= cos_h5;

                        if (idx == num_samples-1) begin
                            state <= FINISH;
                        end else begin
                            idx        <= idx + 1;
                            time_index <= time_index + 1;
                            gen_start  <= 1;
                            state      <= GEN;
                        end
                    end
                end

                FINISH: begin
                    $display("[%0t] ref_window_gen: Done storing %0d samples", $time, num_samples);
                    done  <= 1;
                    state <= IDLE;
                end
            endcase
        end
    end

    //--------------------------------------------------
    // Read port
    //--------------------------------------------------
    always @(posedge clk) begin
        rd_sin_h1 <= mem_sin_h1[rd_addr];
        rd_cos_h1 <= mem_cos_h1[rd_addr];
        rd_sin_h2 <= mem_sin_h2[rd_addr];
        rd_cos_h2 <= mem_cos_h2[rd_addr];
        rd_sin_h3 <= mem_sin_h3[rd_addr];
        rd_cos_h3 <= mem_cos_h3[rd_addr];
        rd_sin_h4 <= mem_sin_h4[rd_addr];
        rd_cos_h4 <= mem_cos_h4[rd_addr];
        rd_sin_h5 <= mem_sin_h5[rd_addr];
        rd_cos_h5 <= mem_cos_h5[rd_addr];
    end

endmodule