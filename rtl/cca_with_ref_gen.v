`timescale 1ns / 1ps

module cca_with_ref_gen (
    input  wire                clk,
    input  wire                reset,
    input  wire                start,

    // EEG data stream
    input  wire signed [23:0]  eeg0, eeg1, eeg2, eeg3,
    input  wire signed [23:0]  eeg4, eeg5, eeg6, eeg7,
    input  wire                sample_valid,
    input  wire [10:0]         num_samples,

    // Target selection
    input  wire [5:0]          target_idx,

    // Final result
    output reg  signed [31:0]  rho_final,
    output reg                 done,

    // Handshake for testbench / higher level
    output reg                 need_pass1,
    output reg                 need_pass2
);

    //--------------------------------------------------
    // Internal signals
    //--------------------------------------------------
    reg         ref_gen_start;
    wire        ref_gen_done;

    reg  [10:0] rd_addr;
    wire signed [15:0] rd_sin_h1, rd_cos_h1;
    wire signed [15:0] rd_sin_h2, rd_cos_h2;
    wire signed [15:0] rd_sin_h3, rd_cos_h3;
    wire signed [15:0] rd_sin_h4, rd_cos_h4;
    wire signed [15:0] rd_sin_h5, rd_cos_h5;

    reg         cca_start;
    wire signed [31:0] cca_rho;
    wire        cca_done;
    wire        cca_need_pass1, cca_need_pass2;

    // Registered versions of the need signals to detect rising edges
    reg         need_pass1_d, need_pass2_d;
    wire        need_pass1_rise = cca_need_pass1 & ~need_pass1_d;
    wire        need_pass2_rise = cca_need_pass2 & ~need_pass2_d;

    // Current harmonic references
    reg signed [15:0] curr_sin_h1, curr_cos_h1;
    reg signed [15:0] curr_sin_h2, curr_cos_h2;
    reg signed [15:0] curr_sin_h3, curr_cos_h3;
    reg signed [15:0] curr_sin_h4, curr_cos_h4;
    reg signed [15:0] curr_sin_h5, curr_cos_h5;

    //--------------------------------------------------
    // Reference Window Generator
    //--------------------------------------------------
    ref_window_gen u_ref_win (
        .clk(clk),
        .reset(reset),
        .start(ref_gen_start),
        .target_idx(target_idx),
        .num_samples(num_samples),
        .done(ref_gen_done),
        .rd_addr(rd_addr),
        .rd_sin_h1(rd_sin_h1), .rd_cos_h1(rd_cos_h1),
        .rd_sin_h2(rd_sin_h2), .rd_cos_h2(rd_cos_h2),
        .rd_sin_h3(rd_sin_h3), .rd_cos_h3(rd_cos_h3),
        .rd_sin_h4(rd_sin_h4), .rd_cos_h4(rd_cos_h4),
        .rd_sin_h5(rd_sin_h5), .rd_cos_h5(rd_cos_h5)
    );

    //--------------------------------------------------
    // Weighted CCA
    //--------------------------------------------------
    cca_weighted_top u_cca (
        .clk(clk),
        .reset(reset),
        .start(cca_start),
        .eeg0(eeg0), .eeg1(eeg1), .eeg2(eeg2), .eeg3(eeg3),
        .eeg4(eeg4), .eeg5(eeg5), .eeg6(eeg6), .eeg7(eeg7),
        .sample_valid(sample_valid),
        .num_samples(num_samples),
        .sin_h1(curr_sin_h1), .cos_h1(curr_cos_h1),
        .sin_h2(curr_sin_h2), .cos_h2(curr_cos_h2),
        .sin_h3(curr_sin_h3), .cos_h3(curr_cos_h3),
        .sin_h4(curr_sin_h4), .cos_h4(curr_cos_h4),
        .sin_h5(curr_sin_h5), .cos_h5(curr_cos_h5),
        .rho_final(cca_rho),
        .done(cca_done),
        .need_pass1(cca_need_pass1),
        .need_pass2(cca_need_pass2)
    );

    //--------------------------------------------------
    // Main Control FSM + Address Control
    //--------------------------------------------------
    localparam IDLE         = 3'd0;
    localparam GEN_REF      = 3'd1;
    localparam START_CCA    = 3'd2;
    localparam RUN_CCA      = 3'd3;
    localparam FINISH       = 3'd4;

    reg [2:0]  state;
    reg [10:0] sample_cnt;

    always @(posedge clk) begin
        if (reset) begin
            state          <= IDLE;
            ref_gen_start  <= 0;
            cca_start      <= 0;
            rd_addr        <= 0;
            sample_cnt     <= 0;
            rho_final      <= 0;
            done           <= 0;
            need_pass1     <= 0;
            need_pass2     <= 0;
            need_pass1_d   <= 0;
            need_pass2_d   <= 0;

            curr_sin_h1 <= 0; curr_cos_h1 <= 0;
            curr_sin_h2 <= 0; curr_cos_h2 <= 0;
            curr_sin_h3 <= 0; curr_cos_h3 <= 0;
            curr_sin_h4 <= 0; curr_cos_h4 <= 0;
            curr_sin_h5 <= 0; curr_cos_h5 <= 0;
        end
        else begin
            ref_gen_start <= 0;
            cca_start     <= 0;
            done          <= 0;

            // Delay the need signals for edge detection
            need_pass1_d <= cca_need_pass1;
            need_pass2_d <= cca_need_pass2;

            // Pass through the need signals
            need_pass1 <= cca_need_pass1;
            need_pass2 <= cca_need_pass2;

            // Continuously register the memory outputs
            curr_sin_h1 <= rd_sin_h1; curr_cos_h1 <= rd_cos_h1;
            curr_sin_h2 <= rd_sin_h2; curr_cos_h2 <= rd_cos_h2;
            curr_sin_h3 <= rd_sin_h3; curr_cos_h3 <= rd_cos_h3;
            curr_sin_h4 <= rd_sin_h4; curr_cos_h4 <= rd_cos_h4;
            curr_sin_h5 <= rd_sin_h5; curr_cos_h5 <= rd_cos_h5;

            //--------------------------------------------------
            // Address control (the critical fix)
            //--------------------------------------------------
            if (need_pass1_rise || need_pass2_rise) begin
                // Reset address at the start of every pass
                rd_addr    <= 0;
                sample_cnt <= 0;
                $display("[%0t] ADDR: Reset rd_addr to 0 (new pass)", $time);
            end
            else if (sample_valid && (state == RUN_CCA)) begin
                // Advance address only while samples are being consumed
                if (sample_cnt < num_samples-1) begin
                    sample_cnt <= sample_cnt + 1;
                    rd_addr    <= rd_addr + 1;
                end
            end

            //--------------------------------------------------
            // Main FSM
            //--------------------------------------------------
            case (state)
                IDLE: begin
                    if (start) begin
                        $display("[%0t] cca_with_ref_gen: Starting for target %0d", $time, target_idx);
                        ref_gen_start <= 1;
                        state <= GEN_REF;
                    end
                end

                GEN_REF: begin
                    if (ref_gen_done) begin
                        $display("[%0t] cca_with_ref_gen: References ready → Starting CCA", $time);
                        rd_addr    <= 0;
                        sample_cnt <= 0;
                        cca_start  <= 1;
                        state      <= START_CCA;
                    end
                end

                START_CCA: begin
                    state <= RUN_CCA;
                end

                RUN_CCA: begin
                    if (cca_done) begin
                        rho_final <= cca_rho;
                        $display("[%0t] cca_with_ref_gen: Final rho = %0d", $time, cca_rho);
                        state <= FINISH;
                    end
                end

                FINISH: begin
                    done  <= 1;
                    $display("[%0t] cca_with_ref_gen: ===== ALL DONE =====", $time);
                    state <= IDLE;
                end
            endcase
        end
    end

endmodule