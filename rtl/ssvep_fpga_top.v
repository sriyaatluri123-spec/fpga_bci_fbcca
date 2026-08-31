`timescale 1ns / 1ps
module ssvep_fpga_top (
    input  wire        clk,
    input  wire [15:0] sw,
    input  wire        btnU,
    input  wire        btnL,
    input  wire        btnR,
    input  wire        btnD,
    input  wire        btnC,
    input  wire        RsRx,
    output wire        RsTx,
    output wire [6:0]  seg,
    output wire [3:0]  an,
    output wire [15:0] led
);
    wire reset = sw[15];

    wire [5:0]  subject, true_target;
    wire [2:0]  block, window_s;
    wire [10:0] num_samples;
    wire        go;
    wire [1:0]  view_mode;
    wire [4:0]  d3, d2, d1, d0;

    host_ui u_ui (
        .clk(clk),
        .reset(reset),
        .sw_val(sw[5:0]),
        .btn_u(btnU),
        .btn_l(btnL),
        .btn_r(btnR),
        .btn_d(btnD),
        .btn_c(btnC),
        .subject(subject),
        .block(block),
        .true_target(true_target),
        .window_s(window_s),
        .num_samples(num_samples),
        .go(go),
        .view_mode(view_mode)
    );

    ui_display u_disp (
        .subject(subject),
        .block(block),
        .true_target(true_target),
        .window_s(window_s),
        .view_mode(view_mode),
        .d3(d3), .d2(d2), .d1(d1), .d0(d0)
    );

    seven_seg u_seg (
        .clk(clk),
        .reset(reset),
        .d3(d3), .d2(d2), .d1(d1), .d0(d0),
        .seg(seg),
        .an(an)
    );

    wire [7:0] rx_data, tx_data;
    wire rx_done, rx_valid, tx_start, tx_busy, tx_done, rx_accept;

    uart_rx u_rx (
        .in(RsRx),
        .clk(clk),
        .reset(reset),
        .rx_data(rx_data),
        .rx_done(rx_done),
        .rx_valid(rx_valid)
    );

    uart_tx u_tx (
        .tx_data(tx_data),
        .clk(clk),
        .reset(reset),
        .start_bit(tx_start),
        .tx(RsTx),
        .tx_busy(tx_busy),
        .tx_done(tx_done)
    );

    wire [23:0] sample;
    wire        sample_valid;

    sample_assembler u_asm (
        .clk(clk),
        .reset(reset | go),
        .rx_data(rx_data),
        .rx_done(rx_done & rx_accept),
        .sample(sample),
        .sample_valid(sample_valid)
    );

    wire        wr_done, rd_en;
    wire [10:0] rd_addr;
    wire [23:0] e0, e1, e2, e3, e4, e5, e6, e7;

    eeg_buffer u_buf (
        .clk(clk),
        .reset(reset | go),
        .wr_en(sample_valid),
        .wr_sample(sample),
        .rd_en(rd_en),
        .rd_addr(rd_addr),
        .rd_ch0(e0), .rd_ch1(e1), .rd_ch2(e2), .rd_ch3(e3),
        .rd_ch4(e4), .rd_ch5(e5), .rd_ch6(e6), .rd_ch7(e7),
        .wr_done(wr_done),
        .num_samples(num_samples)
    );

    wire        cca_start, need_pass1, need_pass2, cca_done, eeg_valid;
    wire signed [31:0] rho_final, best_rho;
    wire [5:0]  target_idx, pred_target;
    wire        busy;
    wire [3:0]  hstate;

    host_ctrl u_hc (
        .clk(clk),
        .reset(reset),
        .go(go),
        .subject(subject),
        .block(block),
        .true_target(true_target),
        .window_s(window_s),
        .num_samples(num_samples),
        .tx_data(tx_data),
        .tx_start(tx_start),
        .tx_busy(tx_busy),
        .tx_done(tx_done),
        .rx_accept(rx_accept),
        .wr_done(wr_done),
        .rd_en(rd_en),
        .rd_addr(rd_addr),
        .cca_start(cca_start),
        .need_pass1(need_pass1),
        .need_pass2(need_pass2),
        .cca_done(cca_done),
        .rho_final(rho_final),
        .target_idx(target_idx),
        .eeg_valid(eeg_valid),
        .pred_target(pred_target),
        .best_rho(best_rho),
        .busy(busy),
        .state(hstate)
    );

    cca_with_ref_gen u_cca (
        .clk(clk),
        .reset(reset | go),
        .start(cca_start),
        .eeg0(e0), .eeg1(e1), .eeg2(e2), .eeg3(e3),
        .eeg4(e4), .eeg5(e5), .eeg6(e6), .eeg7(e7),
        .sample_valid(eeg_valid),
        .num_samples(num_samples),
        .target_idx(target_idx),
        .rho_final(rho_final),
        .done(cca_done),
        .need_pass1(need_pass1),
        .need_pass2(need_pass2)
    );

    assign led[5:0]  = busy ? pred_target :
                       (view_mode==2'd0) ? subject :
                       (view_mode==2'd1) ? {3'b000, block} :
                       (view_mode==2'd2) ? true_target :
                                           {3'b000, window_s};
    assign led[7:6]  = view_mode;
    assign led[11:8] = hstate;
    assign led[12]   = wr_done;
    assign led[13]   = busy;
    assign led[14]   = cca_done;
    assign led[15]   = reset;
endmodule