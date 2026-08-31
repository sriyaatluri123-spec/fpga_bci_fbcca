
module cca_weighted_top (
    input  wire        clk,
    input  wire        reset,
    input  wire        start,
    input  wire signed [23:0] eeg0, eeg1, eeg2, eeg3,
    input  wire signed [23:0] eeg4, eeg5, eeg6, eeg7,
    input  wire        sample_valid,
    input  wire [10:0] num_samples,
    input  wire signed [15:0] sin_h1, cos_h1,
    input  wire signed [15:0] sin_h2, cos_h2,
    input  wire signed [15:0] sin_h3, cos_h3,
    input  wire signed [15:0] sin_h4, cos_h4,
    input  wire signed [15:0] sin_h5, cos_h5,
    output reg  signed [31:0] rho_final,
    output reg         done,
    output reg         need_pass1,
    output reg         need_pass2
);
    localparam IDLE=3'd0, START_HARM=3'd1, WAIT_PASS1=3'd2, WAIT_PASS2=3'd3;
    localparam WAIT_DONE=3'd4, NEXT_HARM=3'd5, COMBINE=3'd6, FINISH=3'd7;

    reg [2:0] state, harm_idx;
    reg core_start, core_reset;
    reg signed [31:0] rho_h [0:4];
    reg signed [15:0] ref_sin, ref_cos;

    always @(*) begin
        case (harm_idx)
            3'd0: begin ref_sin = sin_h1; ref_cos = cos_h1; end
            3'd1: begin ref_sin = sin_h2; ref_cos = cos_h2; end
            3'd2: begin ref_sin = sin_h3; ref_cos = cos_h3; end
            3'd3: begin ref_sin = sin_h4; ref_cos = cos_h4; end
            default: begin ref_sin = sin_h5; ref_cos = cos_h5; end
        endcase
    end

    wire signed [31:0] core_rho;
    wire core_done, core_pass2_ready;

    cca_core u_cca (
        .clk(clk), .reset(reset | core_reset), .start(core_start),
        .eeg0(eeg0), .eeg1(eeg1), .eeg2(eeg2), .eeg3(eeg3),
        .eeg4(eeg4), .eeg5(eeg5), .eeg6(eeg6), .eeg7(eeg7),
        .ref_sin(ref_sin), .ref_cos(ref_cos),
        .sample_valid(sample_valid), .num_samples(num_samples),
        .rho(core_rho), .done(core_done), .pass2_ready(core_pass2_ready)
    );

    reg pass2_ready_sticky;
    always @(posedge clk) begin
        if (reset || core_reset)
            pass2_ready_sticky <= 0;
        else if (core_pass2_ready)
            pass2_ready_sticky <= 1;
        else if (state != WAIT_PASS2)
            pass2_ready_sticky <= 0;
    end

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE; harm_idx <= 0;
            core_start <= 0; core_reset <= 0;
            need_pass1 <= 0; need_pass2 <= 0;
            done <= 0; rho_final <= 0;
            rho_h[0]<=0; rho_h[1]<=0; rho_h[2]<=0; rho_h[3]<=0; rho_h[4]<=0;
        end else begin
            core_start <= 0; core_reset <= 0; done <= 0;
            case (state)
                IDLE: begin
                    need_pass1 <= 0; need_pass2 <= 0;
                    if (start) begin
              
                        harm_idx <= 0; core_reset <= 1; state <= START_HARM;
                    end
                end
                START_HARM: begin
                   
                    core_start <= 1; need_pass1 <= 1; need_pass2 <= 0;
                    state <= WAIT_PASS1;
                end
                WAIT_PASS1: begin
                    need_pass1 <= 1; need_pass2 <= 0;
                    if (pass2_ready_sticky) begin
                        need_pass1 <= 0; need_pass2 <= 1; state <= WAIT_PASS2;
                    end
                end
                WAIT_PASS2: begin
                    need_pass1 <= 0; need_pass2 <= 1;
                    if (!core_pass2_ready && !pass2_ready_sticky) begin
                        need_pass2 <= 0; state <= WAIT_DONE;
                    end
                end
                WAIT_DONE: begin
                    need_pass1 <= 0; need_pass2 <= 0;
                    if (core_done) begin
                        rho_h[harm_idx] <= core_rho;
                       
                        state <= NEXT_HARM;
                    end
                end
                NEXT_HARM: begin
                    if (harm_idx == 3'd4) state <= COMBINE;
                    else begin
                        harm_idx <= harm_idx + 1;
                        core_reset <= 1;
                        state <= START_HARM;
                    end
                end
                COMBINE: begin
                   rho_final <= rho_h[0];
                    state <= FINISH;
                end
                FINISH: begin
                    done <= 1;
                    
                    state <= IDLE;
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule