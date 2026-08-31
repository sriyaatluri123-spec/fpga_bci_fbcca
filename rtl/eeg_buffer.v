`timescale 1ns / 1ps
module eeg_buffer (
    input  wire        clk,
    input  wire        reset,
    input  wire        wr_en,
    input  wire [23:0] wr_sample,
    input  wire        rd_en,
    input  wire [10:0] rd_addr,
    output reg  [23:0] rd_ch0, rd_ch1, rd_ch2, rd_ch3,
    output reg  [23:0] rd_ch4, rd_ch5, rd_ch6, rd_ch7,
    output wire        wr_done,
    input  wire [10:0] num_samples
);
    (* ram_style="block" *) reg [23:0] mem0 [0:2047];
    (* ram_style="block" *) reg [23:0] mem1 [0:2047];
    (* ram_style="block" *) reg [23:0] mem2 [0:2047];
    (* ram_style="block" *) reg [23:0] mem3 [0:2047];
    (* ram_style="block" *) reg [23:0] mem4 [0:2047];
    (* ram_style="block" *) reg [23:0] mem5 [0:2047];
    (* ram_style="block" *) reg [23:0] mem6 [0:2047];
    (* ram_style="block" *) reg [23:0] mem7 [0:2047];

    reg [2:0]  wr_ch;
    reg [10:0] wr_idx;

    assign wr_done = (wr_idx == num_samples) && (num_samples != 11'd0);

    always @(posedge clk) begin
        if (reset) begin
            wr_ch  <= 3'd0;
            wr_idx <= 11'd0;
        end
        else if (wr_en && !wr_done) begin
            case (wr_ch)
                3'd0: mem0[wr_idx] <= wr_sample;
                3'd1: mem1[wr_idx] <= wr_sample;
                3'd2: mem2[wr_idx] <= wr_sample;
                3'd3: mem3[wr_idx] <= wr_sample;
                3'd4: mem4[wr_idx] <= wr_sample;
                3'd5: mem5[wr_idx] <= wr_sample;
                3'd6: mem6[wr_idx] <= wr_sample;
                default: mem7[wr_idx] <= wr_sample;
            endcase
            if (wr_ch == 3'd7) begin
                wr_ch  <= 3'd0;
                wr_idx <= wr_idx + 1'b1;
            end
            else
                wr_ch <= wr_ch + 1'b1;
        end
    end

    always @(posedge clk) begin
        if (rd_en) begin
            rd_ch0 <= mem0[rd_addr];
            rd_ch1 <= mem1[rd_addr];
            rd_ch2 <= mem2[rd_addr];
            rd_ch3 <= mem3[rd_addr];
            rd_ch4 <= mem4[rd_addr];
            rd_ch5 <= mem5[rd_addr];
            rd_ch6 <= mem6[rd_addr];
            rd_ch7 <= mem7[rd_addr];
        end
    end
endmodule

`timescale 1ns / 1ps
module host_ctrl (
    input  wire        clk,
    input  wire        reset,
    input  wire        go,
    input  wire [5:0]  subject,
    input  wire [2:0]  block,
    input  wire [5:0]  true_target,
    input  wire [2:0]  window_s,
    input  wire [10:0] num_samples,
    output reg  [7:0]  tx_data,
    output reg         tx_start,
    input  wire        tx_busy,
    input  wire        tx_done,
    output reg         rx_accept,
    input  wire        wr_done,
    output reg         rd_en,
    output reg  [10:0] rd_addr,
    output reg         cca_start,
    input  wire        need_pass1,
    input  wire        need_pass2,
    input  wire        cca_done,
    input  wire signed [31:0] rho_final,
    output reg  [5:0]  target_idx,
    output reg         eeg_valid,
    output reg  [5:0]  pred_target,
    output reg  signed [31:0] best_rho,
    output reg         busy,
    output reg  [3:0]  state
);
    localparam S_IDLE   = 4'd0;
    localparam S_TXREQ  = 4'd1;
    localparam S_TXWAIT = 4'd2;
    localparam S_RX     = 4'd3;
    localparam S_TSTART = 4'd4;
    localparam S_WAITP  = 4'd5;
    localparam S_PLAY   = 4'd6;
    localparam S_WAITD  = 4'd7;
    localparam S_TXRES  = 4'd8;
    localparam S_TXRW   = 4'd9;

    reg [2:0] req_i, res_i;
    reg [7:0] req_bytes [0:7];
    reg [7:0] res_bytes [0:7];
    reg       need1_d, need2_d;
    wire      need1_p = need_pass1 & ~need1_d;
    wire      need2_p = need_pass2 & ~need2_d;
    reg [10:0] play_n;

    always @(posedge clk) begin
        if (reset) begin
            state <= S_IDLE;
            tx_start <= 0;
            tx_data <= 0;
            req_i <= 0;
            res_i <= 0;
            rx_accept <= 0;
            cca_start <= 0;
            target_idx <= 0;
            rd_en <= 0;
            rd_addr <= 0;
            eeg_valid <= 0;
            pred_target <= 1;
            best_rho <= 0;
            busy <= 0;
            play_n <= 0;
            need1_d <= 0;
            need2_d <= 0;
        end else begin
            tx_start  <= 0;
            cca_start <= 0;
            eeg_valid <= 0;
            rd_en     <= 0;
            rx_accept <= (state == S_RX);
            need1_d   <= need_pass1;
            need2_d   <= need_pass2;

            case (state)
                S_IDLE: begin
                    busy <= 0;
                    if (go) begin
                        busy <= 1;
                        req_bytes[0] <= 8'hA5;
                        req_bytes[1] <= {2'b0, subject};
                        req_bytes[2] <= {5'b0, block};
                        req_bytes[3] <= {2'b0, true_target};
                        req_bytes[4] <= {5'b0, window_s};
                        req_bytes[5] <= num_samples[7:0];
                        req_bytes[6] <= {5'b0, num_samples[10:8]};
                        req_bytes[7] <= 8'h5A;
                        req_i <= 0;
                        target_idx <= 0;
                        pred_target <= 1;
                        best_rho <= 0;
                        state <= S_TXREQ;
                    end
                end

                S_TXREQ: begin
                    if (!tx_busy) begin
                        tx_data  <= req_bytes[req_i];
                        tx_start <= 1;
                        state    <= S_TXWAIT;
                    end
                end

                S_TXWAIT: begin
                    if (tx_done) begin
                        if (req_i == 3'd7)
                            state <= S_RX;
                        else begin
                            req_i <= req_i + 1;
                            state <= S_TXREQ;
                        end
                    end
                end

                S_RX: begin
                    if (wr_done)
                        state <= S_TSTART;
                end

                S_TSTART: begin
                    cca_start <= 1;
                    state <= S_WAITP;
                end

                S_WAITP: begin
                    if (cca_done)
                        state <= S_WAITD;
                    else if (need1_p || need2_p) begin
                        rd_addr <= 0;
                        play_n  <= 0;
                        rd_en   <= 1;
                        state   <= S_PLAY;
                    end
                end

                S_PLAY: begin
                    eeg_valid <= 1;
                    if (play_n == num_samples - 1)
                        state <= S_WAITP;
                    else begin
                        play_n  <= play_n + 1;
                        rd_addr <= play_n + 1;
                        rd_en   <= 1;
                    end
                end

                S_WAITD: begin
                    if (rho_final > best_rho) begin
                        best_rho    <= rho_final;
                        pred_target <= target_idx + 6'd1;
                    end
                    if (target_idx == 6'd39) begin
                        res_bytes[0] <= 8'hC3;
                        res_bytes[1] <= {2'b0, pred_target};
                        res_bytes[2] <= best_rho[7:0];
                        res_bytes[3] <= best_rho[15:8];
                        res_bytes[4] <= best_rho[23:16];
                        res_bytes[5] <= best_rho[31:24];
                        res_bytes[6] <= {2'b0, subject};
                        res_bytes[7] <= {5'b0, window_s};
                        res_i <= 0;
                        state <= S_TXRES;
                    end else begin
                        target_idx <= target_idx + 1;
                        state <= S_TSTART;
                    end
                end

                S_TXRES: begin
                    if (!tx_busy) begin
                        tx_data  <= res_bytes[res_i];
                        tx_start <= 1;
                        state    <= S_TXRW;
                    end
                end

                S_TXRW: begin
                    if (tx_done) begin
                        if (res_i == 3'd7)
                            state <= S_IDLE;
                        else begin
                            res_i <= res_i + 1;
                            state <= S_TXRES;
                        end
                    end
                end

                default: state <= S_IDLE;
            endcase
        end
    end
endmodule
