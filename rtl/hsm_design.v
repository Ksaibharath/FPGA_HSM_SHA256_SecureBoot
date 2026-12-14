//============================================================================
// HSM DESIGN - ALL SYNTHESIZABLE MODULES
// File: hsm_design.v
// Add as: DESIGN SOURCE
// Set Top: hsm_top
//============================================================================

`timescale 1ns / 1ps

//============================================================================
// MODULE 1: SHA-256 ROUND CONSTANTS
//============================================================================
module sha256_constants (
    input  wire [5:0] round,
    output reg  [31:0] K
);
    always @(*) begin
        case (round)
            6'd0 : K = 32'h428a2f98;  6'd1 : K = 32'h71374491;
            6'd2 : K = 32'hb5c0fbcf;  6'd3 : K = 32'he9b5dba5;
            6'd4 : K = 32'h3956c25b;  6'd5 : K = 32'h59f111f1;
            6'd6 : K = 32'h923f82a4;  6'd7 : K = 32'hab1c5ed5;
            6'd8 : K = 32'hd807aa98;  6'd9 : K = 32'h12835b01;
            6'd10: K = 32'h243185be;  6'd11: K = 32'h550c7dc3;
            6'd12: K = 32'h72be5d74;  6'd13: K = 32'h80deb1fe;
            6'd14: K = 32'h9bdc06a7;  6'd15: K = 32'hc19bf174;
            6'd16: K = 32'he49b69c1;  6'd17: K = 32'hefbe4786;
            6'd18: K = 32'h0fc19dc6;  6'd19: K = 32'h240ca1cc;
            6'd20: K = 32'h2de92c6f;  6'd21: K = 32'h4a7484aa;
            6'd22: K = 32'h5cb0a9dc;  6'd23: K = 32'h76f988da;
            6'd24: K = 32'h983e5152;  6'd25: K = 32'ha831c66d;
            6'd26: K = 32'hb00327c8;  6'd27: K = 32'hbf597fc7;
            6'd28: K = 32'hc6e00bf3;  6'd29: K = 32'hd5a79147;
            6'd30: K = 32'h06ca6351;  6'd31: K = 32'h14292967;
            6'd32: K = 32'h27b70a85;  6'd33: K = 32'h2e1b2138;
            6'd34: K = 32'h4d2c6dfc;  6'd35: K = 32'h53380d13;
            6'd36: K = 32'h650a7354;  6'd37: K = 32'h766a0abb;
            6'd38: K = 32'h81c2c92e;  6'd39: K = 32'h92722c85;
            6'd40: K = 32'ha2bfe8a1;  6'd41: K = 32'ha81a664b;
            6'd42: K = 32'hc24b8b70;  6'd43: K = 32'hc76c51a3;
            6'd44: K = 32'hd192e819;  6'd45: K = 32'hd6990624;
            6'd46: K = 32'hf40e3585;  6'd47: K = 32'h106aa070;
            6'd48: K = 32'h19a4c116;  6'd49: K = 32'h1e376c08;
            6'd50: K = 32'h2748774c;  6'd51: K = 32'h34b0bcb5;
            6'd52: K = 32'h391c0cb3;  6'd53: K = 32'h4ed8aa4a;
            6'd54: K = 32'h5b9cca4f;  6'd55: K = 32'h682e6ff3;
            6'd56: K = 32'h748f82ee;  6'd57: K = 32'h78a5636f;
            6'd58: K = 32'h84c87814;  6'd59: K = 32'h8cc70208;
            6'd60: K = 32'h90befffa;  6'd61: K = 32'ha4506ceb;
            6'd62: K = 32'hbef9a3f7;  6'd63: K = 32'h5be0cd19;
            default: K = 32'h00000000;
        endcase
    end
endmodule


//============================================================================
// MODULE 2: SHA-256 MESSAGE SCHEDULER
//============================================================================
module sha256_msg_scheduler (
    input  wire         clk,
    input  wire         rst_n,
    input  wire         start,
    input  wire         next_w,
    input  wire [511:0] msg_block,
    output wire [31:0]  W,
    output wire         w_valid
);
    reg [31:0] w_mem [0:15];
    reg [5:0]  w_counter;
    reg        active;

    wire [31:0] s0_in = w_mem[1];
    wire [31:0] sigma0 = {s0_in[6:0], s0_in[31:7]} ^
                          {s0_in[17:0], s0_in[31:18]} ^
                          {3'b000, s0_in[31:3]};

    wire [31:0] s1_in = w_mem[14];
    wire [31:0] sigma1 = {s1_in[16:0], s1_in[31:17]} ^
                          {s1_in[18:0], s1_in[31:19]} ^
                          {10'b0, s1_in[31:10]};

    wire [31:0] w_new = sigma1 + w_mem[9] + sigma0 + w_mem[0];

    assign W = w_mem[0];
    assign w_valid = active;

    integer i;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            w_counter <= 6'd0;
            active    <= 1'b0;
            for (i = 0; i < 16; i = i + 1)
                w_mem[i] <= 32'd0;
        end else if (start) begin
            w_mem[0]  <= msg_block[511:480];
            w_mem[1]  <= msg_block[479:448];
            w_mem[2]  <= msg_block[447:416];
            w_mem[3]  <= msg_block[415:384];
            w_mem[4]  <= msg_block[383:352];
            w_mem[5]  <= msg_block[351:320];
            w_mem[6]  <= msg_block[319:288];
            w_mem[7]  <= msg_block[287:256];
            w_mem[8]  <= msg_block[255:224];
            w_mem[9]  <= msg_block[223:192];
            w_mem[10] <= msg_block[191:160];
            w_mem[11] <= msg_block[159:128];
            w_mem[12] <= msg_block[127:96];
            w_mem[13] <= msg_block[95:64];
            w_mem[14] <= msg_block[63:32];
            w_mem[15] <= msg_block[31:0];
            w_counter <= 6'd0;
            active    <= 1'b1;
        end else if (next_w && active) begin
            if (w_counter < 6'd63) begin
                w_counter <= w_counter + 6'd1;
                for (i = 0; i < 15; i = i + 1)
                    w_mem[i] <= w_mem[i+1];
                if (w_counter >= 6'd15)
                    w_mem[15] <= w_new;
                else
                    w_mem[15] <= 32'd0;
            end else begin
                active <= 1'b0;
            end
        end
    end
endmodule


//============================================================================
// MODULE 3: SHA-256 COMPRESSION FUNCTION
//============================================================================
module sha256_compression (
    input  wire         clk,
    input  wire         rst_n,
    input  wire         start,
    input  wire         round_en,
    input  wire [31:0]  W,
    input  wire [31:0]  K,
    input  wire [255:0] H_in,
    output wire [255:0] H_out,
    output wire         done
);
    reg [31:0] a, b, c, d, e, f, g, h;
    reg [5:0]  round_count;
    reg        processing;
    reg [31:0] H0, H1, H2, H3, H4, H5, H6, H7;

    wire [31:0] Sigma0 = {a[1:0], a[31:2]} ^ {a[12:0], a[31:13]} ^
                          {a[21:0], a[31:22]};
    wire [31:0] Sigma1 = {e[5:0], e[31:6]} ^ {e[10:0], e[31:11]} ^
                          {e[24:0], e[31:25]};
    wire [31:0] Ch  = (e & f) ^ (~e & g);
    wire [31:0] Maj = (a & b) ^ (a & c) ^ (b & c);
    wire [31:0] T1  = h + Sigma1 + Ch + K + W;
    wire [31:0] T2  = Sigma0 + Maj;

    assign done  = (round_count == 6'd63) && !processing;
    assign H_out = {H0 + a, H1 + b, H2 + c, H3 + d,
                    H4 + e, H5 + f, H6 + g, H7 + h};

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            a <= 32'd0; b <= 32'd0; c <= 32'd0; d <= 32'd0;
            e <= 32'd0; f <= 32'd0; g <= 32'd0; h <= 32'd0;
            H0 <= 32'd0; H1 <= 32'd0; H2 <= 32'd0; H3 <= 32'd0;
            H4 <= 32'd0; H5 <= 32'd0; H6 <= 32'd0; H7 <= 32'd0;
            round_count <= 6'd0;
            processing  <= 1'b0;
        end else if (start) begin
            a <= H_in[255:224]; b <= H_in[223:192];
            c <= H_in[191:160]; d <= H_in[159:128];
            e <= H_in[127:96];  f <= H_in[95:64];
            g <= H_in[63:32];   h <= H_in[31:0];
            H0 <= H_in[255:224]; H1 <= H_in[223:192];
            H2 <= H_in[191:160]; H3 <= H_in[159:128];
            H4 <= H_in[127:96];  H5 <= H_in[95:64];
            H6 <= H_in[63:32];   H7 <= H_in[31:0];
            round_count <= 6'd0;
            processing  <= 1'b1;
        end else if (round_en && processing) begin
            h <= g; g <= f; f <= e;
            e <= d + T1;
            d <= c; c <= b; b <= a;
            a <= T1 + T2;
            if (round_count == 6'd63)
                processing <= 1'b0;
            else
                round_count <= round_count + 6'd1;
        end
    end
endmodule


//============================================================================
// MODULE 4: SHA-256 PADDING
//============================================================================
module sha256_padding (
    input  wire         clk,
    input  wire         rst_n,
    input  wire         start,
    input  wire [511:0] msg_in,
    input  wire [63:0]  msg_len_bits,
    output reg  [511:0] padded_block,
    output reg          pad_valid
);
    localparam S_IDLE = 2'd0, S_PAD = 2'd1, S_DONE = 2'd2;
    reg [1:0] state;

    wire [5:0] byte_pos = msg_len_bits[8:3];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state        <= S_IDLE;
            padded_block <= 512'd0;
            pad_valid    <= 1'b0;
        end else begin
            case (state)
                S_IDLE: begin
                    pad_valid <= 1'b0;
                    if (start)
                        state <= S_PAD;
                end

                S_PAD: begin
                    if (msg_len_bits == 64'd0) begin
                        padded_block <= {8'h80, 440'b0, msg_len_bits};
                    end else if (msg_len_bits == 64'd512) begin
                        padded_block <= msg_in;
                    end else begin
                        padded_block <= 512'd0;
                        padded_block[511 -: 448] <= msg_in[511 -: 448];
                        case (byte_pos)
                            6'd0:  padded_block <= {8'h80, 440'b0, msg_len_bits};
                            6'd1:  padded_block <= {msg_in[511:504], 8'h80, 432'b0, msg_len_bits};
                            6'd2:  padded_block <= {msg_in[511:496], 8'h80, 424'b0, msg_len_bits};
                            6'd3:  padded_block <= {msg_in[511:488], 8'h80, 416'b0, msg_len_bits};
                            6'd4:  padded_block <= {msg_in[511:480], 8'h80, 408'b0, msg_len_bits};
                            6'd5:  padded_block <= {msg_in[511:472], 8'h80, 400'b0, msg_len_bits};
                            6'd6:  padded_block <= {msg_in[511:464], 8'h80, 392'b0, msg_len_bits};
                            6'd7:  padded_block <= {msg_in[511:456], 8'h80, 384'b0, msg_len_bits};
                            6'd8:  padded_block <= {msg_in[511:448], 8'h80, 376'b0, msg_len_bits};
                            6'd16: padded_block <= {msg_in[511:384], 8'h80, 312'b0, msg_len_bits};
                            6'd24: padded_block <= {msg_in[511:320], 8'h80, 248'b0, msg_len_bits};
                            6'd32: padded_block <= {msg_in[511:256], 8'h80, 184'b0, msg_len_bits};
                            6'd48: padded_block <= {msg_in[511:128], 8'h80, 56'b0, msg_len_bits};
                            6'd55: padded_block <= {msg_in[511:72], 8'h80, msg_len_bits};
                            default: padded_block <= {msg_in[511:480], 8'h80, 408'b0, msg_len_bits};
                        endcase
                    end
                    pad_valid <= 1'b1;
                    state     <= S_DONE;
                end

                S_DONE: begin
                    pad_valid <= 1'b0;
                    state     <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end
endmodule


//============================================================================
// MODULE 5: SHA-256 CORE
//============================================================================
module sha256_core (
    input  wire         clk,
    input  wire         rst_n,
    input  wire         start,
    input  wire [511:0] msg_in,
    input  wire [63:0]  msg_len_bits,
    output wire [255:0] hash_out,
    output wire         hash_valid,
    output wire         busy
);
    localparam [255:0] H_INIT = {
        32'h6a09e667, 32'hbb67ae85, 32'h3c6ef372, 32'ha54ff53a,
        32'h510e527f, 32'h9b05688c, 32'h1f83d9ab, 32'h5be0cd19
    };

    localparam [2:0] S_IDLE  = 3'd0, S_PAD   = 3'd1,
                     S_LOAD  = 3'd2, S_ROUND = 3'd3, S_DONE = 3'd4;

    reg [2:0]  state, next_state;
    reg [5:0]  round_counter;
    reg        pad_start;
    reg        sched_start, sched_next;
    reg        comp_start, comp_round_en;
    reg [255:0] hash_result;
    reg         hash_valid_reg;

    wire [511:0] padded_block;
    wire         pad_valid;
    wire [31:0]  W, K;
    wire         w_valid;
    wire [255:0] comp_H_out;
    wire         comp_done;

    assign hash_out   = hash_result;
    assign hash_valid = hash_valid_reg;
    assign busy       = (state != S_IDLE);

    sha256_padding u_pad (
        .clk(clk), .rst_n(rst_n), .start(pad_start),
        .msg_in(msg_in), .msg_len_bits(msg_len_bits),
        .padded_block(padded_block), .pad_valid(pad_valid)
    );

    sha256_msg_scheduler u_sched (
        .clk(clk), .rst_n(rst_n), .start(sched_start),
        .next_w(sched_next), .msg_block(padded_block),
        .W(W), .w_valid(w_valid)
    );

    sha256_constants u_const (
        .round(round_counter), .K(K)
    );

    sha256_compression u_comp (
        .clk(clk), .rst_n(rst_n), .start(comp_start),
        .round_en(comp_round_en), .W(W), .K(K),
        .H_in(H_INIT), .H_out(comp_H_out), .done(comp_done)
    );

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) state <= S_IDLE;
        else        state <= next_state;
    end

    always @(*) begin
        next_state = state;
        case (state)
            S_IDLE:  if (start)     next_state = S_PAD;
            S_PAD:   if (pad_valid) next_state = S_LOAD;
            S_LOAD:                 next_state = S_ROUND;
            S_ROUND: if (round_counter == 6'd63) next_state = S_DONE;
            S_DONE:                 next_state = S_IDLE;
            default:                next_state = S_IDLE;
        endcase
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            round_counter  <= 6'd0;
            pad_start      <= 1'b0;
            sched_start    <= 1'b0;
            sched_next     <= 1'b0;
            comp_start     <= 1'b0;
            comp_round_en  <= 1'b0;
            hash_valid_reg <= 1'b0;
            hash_result    <= 256'd0;
        end else begin
            pad_start      <= 1'b0;
            sched_start    <= 1'b0;
            sched_next     <= 1'b0;
            comp_start     <= 1'b0;
            comp_round_en  <= 1'b0;
            hash_valid_reg <= 1'b0;

            case (state)
                S_IDLE: begin
                    if (start) begin
                        pad_start     <= 1'b1;
                        round_counter <= 6'd0;
                    end
                end
                S_PAD: begin
                    if (pad_valid) begin
                        sched_start <= 1'b1;
                        comp_start  <= 1'b1;
                    end
                end
                S_LOAD: begin
                    comp_round_en <= 1'b1;
                    sched_next    <= 1'b1;
                    round_counter <= 6'd1;
                end
                S_ROUND: begin
                    comp_round_en <= 1'b1;
                    sched_next    <= 1'b1;
                    if (round_counter < 6'd63)
                        round_counter <= round_counter + 6'd1;
                end
                S_DONE: begin
                    hash_result    <= comp_H_out;
                    hash_valid_reg <= 1'b1;
                end
            endcase
        end
    end
endmodule


//============================================================================
// MODULE 6: FIRMWARE MEMORY
//============================================================================
module firmware_memory (
    input  wire        clk,
    input  wire [5:0]  addr,
    output reg  [31:0] data,
    input  wire        tamper_inject
);
    reg [31:0] mem [0:63];
    integer i;

    initial begin
        mem[0]  = 32'hE3A00000;
        mem[1]  = 32'hE3A01001;
        mem[2]  = 32'hE0800001;
        mem[3]  = 32'hE3500064;
        mem[4]  = 32'h1AFFFFFC;
        mem[5]  = 32'hE3A0C00E;
        mem[6]  = 32'hEE0C0F10;
        mem[7]  = 32'hF57FF04F;
        mem[8]  = 32'hF57FF06F;
        mem[9]  = 32'hE3A00001;
        mem[10] = 32'hE5801000;
        mem[11] = 32'hE59F0000;
        mem[12] = 32'hE12FFF10;
        mem[13] = 32'h00000000;
        mem[14] = 32'hDEADBEEF;
        mem[15] = 32'hCAFEBABE;
        for (i = 16; i < 64; i = i + 1)
            mem[i] = 32'hFF000000 + i;
    end

    always @(posedge clk) begin
        if (tamper_inject && addr == 6'd2)
            data <= 32'hDEADDEAD;
        else
            data <= mem[addr];
    end
endmodule


//============================================================================
// MODULE 7: SECURE BOOT CONTROLLER
//============================================================================
module secure_boot_controller (
    input  wire         clk,
    input  wire         rst_n,
    input  wire         boot_trigger,
    output reg  [5:0]   fw_addr,
    input  wire [31:0]  fw_data,
    output reg          sha_start,
    output reg  [511:0] sha_msg,
    output reg  [63:0]  sha_msg_len,
    input  wire [255:0] sha_hash,
    input  wire         sha_hash_valid,
    input  wire         sha_busy,
    output reg          cpu_reset_n,
    output reg          boot_success,
    output reg          boot_fail,
    output reg  [3:0]   boot_state_out,
    output reg          alarm
);
    reg [255:0] golden_hash;
    reg         golden_hash_set;

    localparam [3:0] S_IDLE       = 4'd0,
                     S_READ_FW    = 4'd1,
                     S_READ_WAIT  = 4'd2,
                     S_COLLECT    = 4'd3,
                     S_HASH_START = 4'd4,
                     S_HASH_WAIT  = 4'd5,
                     S_COMPARE    = 4'd6,
                     S_BOOT_PASS  = 4'd7,
                     S_BOOT_FAIL  = 4'd8,
                     S_SET_GOLDEN = 4'd9;

    reg [3:0]   state;
    reg [5:0]   word_count;
    reg [511:0] fw_buffer;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state           <= S_IDLE;
            fw_addr         <= 6'd0;
            sha_start       <= 1'b0;
            sha_msg         <= 512'd0;
            sha_msg_len     <= 64'd0;
            cpu_reset_n     <= 1'b0;
            boot_success    <= 1'b0;
            boot_fail       <= 1'b0;
            boot_state_out  <= 4'd0;
            alarm           <= 1'b0;
            word_count      <= 6'd0;
            fw_buffer       <= 512'd0;
            golden_hash     <= 256'd0;
            golden_hash_set <= 1'b0;
        end else begin
            sha_start      <= 1'b0;
            boot_state_out <= state;

            case (state)
                S_IDLE: begin
                    if (boot_trigger) begin
                        state        <= S_READ_FW;
                        fw_addr      <= 6'd0;
                        word_count   <= 6'd0;
                        fw_buffer    <= 512'd0;
                        boot_success <= 1'b0;
                        boot_fail    <= 1'b0;
                        cpu_reset_n  <= 1'b0;
                    end
                end

                S_READ_FW: begin
                    fw_addr <= word_count;
                    state   <= S_READ_WAIT;
                end

                S_READ_WAIT: begin
                    state <= S_COLLECT;
                end

                S_COLLECT: begin
                    case (word_count)
                        6'd0:  fw_buffer[511:480] <= fw_data;
                        6'd1:  fw_buffer[479:448] <= fw_data;
                        6'd2:  fw_buffer[447:416] <= fw_data;
                        6'd3:  fw_buffer[415:384] <= fw_data;
                        6'd4:  fw_buffer[383:352] <= fw_data;
                        6'd5:  fw_buffer[351:320] <= fw_data;
                        6'd6:  fw_buffer[319:288] <= fw_data;
                        6'd7:  fw_buffer[287:256] <= fw_data;
                        6'd8:  fw_buffer[255:224] <= fw_data;
                        6'd9:  fw_buffer[223:192] <= fw_data;
                        6'd10: fw_buffer[191:160] <= fw_data;
                        6'd11: fw_buffer[159:128] <= fw_data;
                        6'd12: fw_buffer[127:96]  <= fw_data;
                        6'd13: fw_buffer[95:64]   <= fw_data;
                        6'd14: fw_buffer[63:32]   <= fw_data;
                        6'd15: fw_buffer[31:0]    <= fw_data;
                        default: ;
                    endcase

                    if (word_count == 6'd15)
                        state <= S_HASH_START;
                    else begin
                        word_count <= word_count + 6'd1;
                        state      <= S_READ_FW;
                    end
                end

                S_HASH_START: begin
                    if (!sha_busy) begin
                        sha_msg     <= fw_buffer;
                        sha_msg_len <= 64'd512;
                        sha_start   <= 1'b1;
                        state       <= S_HASH_WAIT;
                    end
                end

                S_HASH_WAIT: begin
                    if (sha_hash_valid) begin
                        if (!golden_hash_set)
                            state <= S_SET_GOLDEN;
                        else
                            state <= S_COMPARE;
                    end
                end

                S_SET_GOLDEN: begin
                    golden_hash     <= sha_hash;
                    golden_hash_set <= 1'b1;
                    cpu_reset_n     <= 1'b1;
                    boot_success    <= 1'b1;
                    state           <= S_IDLE;
                end

                S_COMPARE: begin
                    if (sha_hash == golden_hash)
                        state <= S_BOOT_PASS;
                    else
                        state <= S_BOOT_FAIL;
                end

                S_BOOT_PASS: begin
                    cpu_reset_n  <= 1'b1;
                    boot_success <= 1'b1;
                    boot_fail    <= 1'b0;
                    alarm        <= 1'b0;
                    state        <= S_IDLE;
                end

                S_BOOT_FAIL: begin
                    cpu_reset_n  <= 1'b0;
                    boot_success <= 1'b0;
                    boot_fail    <= 1'b1;
                    alarm        <= 1'b1;
                    state        <= S_IDLE;
                end

                default: state <= S_IDLE;
            endcase
        end
    end
endmodule


//============================================================================
// MODULE 8: TRNG
//============================================================================
module trng (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        enable,
    input  wire        read_ack,
    output wire [31:0] random_out,
    output reg         valid
);
    reg [31:0] lfsr, lfsr2;
    reg [4:0]  bit_count;

    wire feedback  = lfsr[31] ^ lfsr[21] ^ lfsr[1] ^ lfsr[0];
    wire feedback2 = lfsr2[31] ^ lfsr2[28] ^ lfsr2[19] ^ lfsr2[3];

    assign random_out = lfsr;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            lfsr      <= 32'hACE1CAFE;
            lfsr2     <= 32'hDEADBEEF;
            valid     <= 1'b0;
            bit_count <= 5'd0;
        end else begin
            if (read_ack) valid <= 1'b0;
            if (enable) begin
                lfsr      <= {lfsr[30:0], feedback};
                lfsr2     <= {lfsr2[30:0], feedback2};
                bit_count <= bit_count + 5'd1;
                if (bit_count == 5'd31) begin
                    valid <= 1'b1;
                    lfsr  <= lfsr ^ lfsr2;
                end
            end
        end
    end
endmodule


//============================================================================
// MODULE 9: SECURE KEY STORE
//============================================================================
module secure_key_store (
    input  wire         clk,
    input  wire         rst_n,
    input  wire         key_write,
    input  wire [1:0]   key_slot,
    input  wire [255:0] key_data_in,
    input  wire [1:0]   key_slot_rd,
    output reg  [255:0] key_data_out,
    output reg          key_valid,
    input  wire         zeroize,
    input  wire         lock,
    output reg          locked,
    output reg          zeroized
);
    reg [255:0] keys [0:3];
    reg [3:0]   slot_valid;
    integer i;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < 4; i = i + 1) keys[i] <= 256'd0;
            slot_valid   <= 4'b0000;
            key_data_out <= 256'd0;
            key_valid    <= 1'b0;
            locked       <= 1'b0;
            zeroized     <= 1'b0;
        end else if (zeroize) begin
            for (i = 0; i < 4; i = i + 1) keys[i] <= 256'd0;
            slot_valid   <= 4'b0000;
            zeroized     <= 1'b1;
            key_valid    <= 1'b0;
            key_data_out <= 256'd0;
        end else begin
            if (lock) locked <= 1'b1;
            if (key_write && !locked && !zeroized) begin
                keys[key_slot]       <= key_data_in;
                slot_valid[key_slot] <= 1'b1;
            end
            key_data_out <= keys[key_slot_rd];
            key_valid    <= slot_valid[key_slot_rd];
        end
    end
endmodule


//============================================================================
// MODULE 10: TAMPER DETECTOR
//============================================================================
module tamper_detector (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       voltage_alert,
    input  wire       temperature_alert,
    input  wire       clock_glitch,
    input  wire       boot_fail_event,
    input  wire [3:0] fail_threshold,
    output reg        tamper_detected,
    output reg        key_zeroize,
    output reg  [7:0] tamper_status,
    output reg  [3:0] fail_counter
);
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            tamper_detected <= 1'b0;
            key_zeroize     <= 1'b0;
            tamper_status   <= 8'd0;
            fail_counter    <= 4'd0;
        end else begin
            key_zeroize <= 1'b0;
            if (voltage_alert) begin
                tamper_status[0] <= 1'b1;
                tamper_detected  <= 1'b1;
                key_zeroize      <= 1'b1;
                tamper_status[4] <= 1'b1;
            end
            if (temperature_alert) begin
                tamper_status[1] <= 1'b1;
                tamper_detected  <= 1'b1;
                key_zeroize      <= 1'b1;
                tamper_status[4] <= 1'b1;
            end
            if (clock_glitch) begin
                tamper_status[2] <= 1'b1;
                tamper_detected  <= 1'b1;
                key_zeroize      <= 1'b1;
                tamper_status[4] <= 1'b1;
            end
            if (boot_fail_event) begin
                fail_counter <= fail_counter + 4'd1;
                if (fail_counter + 4'd1 >= fail_threshold) begin
                    tamper_status[3] <= 1'b1;
                    tamper_detected  <= 1'b1;
                    key_zeroize      <= 1'b1;
                    tamper_status[4] <= 1'b1;
                end
            end
        end
    end
endmodule


//============================================================================
// MODULE 11: UART TX
//============================================================================
module uart_tx #(
    parameter CLKS_PER_BIT = 87
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       tx_start,
    input  wire [7:0] tx_data,
    output reg        tx_out,
    output reg        tx_busy,
    output reg        tx_done
);
    localparam [2:0] S_IDLE=3'd0, S_START=3'd1, S_DATA=3'd2,
                     S_STOP=3'd3, S_DONE=3'd4;
    reg [2:0]  state;
    reg [15:0] clk_count;
    reg [2:0]  bit_index;
    reg [7:0]  tx_shift;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= S_IDLE;
            tx_out    <= 1'b1;
            tx_busy   <= 1'b0;
            tx_done   <= 1'b0;
            clk_count <= 16'd0;
            bit_index <= 3'd0;
            tx_shift  <= 8'd0;
        end else begin
            tx_done <= 1'b0;
            case (state)
                S_IDLE: begin
                    tx_out <= 1'b1;
                    if (tx_start) begin
                        tx_shift  <= tx_data;
                        tx_busy   <= 1'b1;
                        state     <= S_START;
                        clk_count <= 16'd0;
                    end
                end
                S_START: begin
                    tx_out <= 1'b0;
                    if (clk_count == CLKS_PER_BIT - 1) begin
                        clk_count <= 16'd0;
                        bit_index <= 3'd0;
                        state     <= S_DATA;
                    end else
                        clk_count <= clk_count + 16'd1;
                end
                S_DATA: begin
                    tx_out <= tx_shift[bit_index];
                    if (clk_count == CLKS_PER_BIT - 1) begin
                        clk_count <= 16'd0;
                        if (bit_index == 3'd7)
                            state <= S_STOP;
                        else
                            bit_index <= bit_index + 3'd1;
                    end else
                        clk_count <= clk_count + 16'd1;
                end
                S_STOP: begin
                    tx_out <= 1'b1;
                    if (clk_count == CLKS_PER_BIT - 1) begin
                        state   <= S_DONE;
                        tx_busy <= 1'b0;
                        tx_done <= 1'b1;
                    end else
                        clk_count <= clk_count + 16'd1;
                end
                S_DONE: state <= S_IDLE;
                default: state <= S_IDLE;
            endcase
        end
    end
endmodule


//============================================================================
// MODULE 12: UART RX
//============================================================================
module uart_rx #(
    parameter CLKS_PER_BIT = 87
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       rx_in,
    output reg  [7:0] rx_data,
    output reg        rx_valid
);
    localparam [2:0] S_IDLE=3'd0, S_START=3'd1, S_DATA=3'd2, S_STOP=3'd3;
    reg [2:0]  state;
    reg [15:0] clk_count;
    reg [2:0]  bit_index;
    reg [7:0]  rx_shift;
    reg        rx_s1, rx_s2;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_s1 <= 1'b1;
            rx_s2 <= 1'b1;
        end else begin
            rx_s1 <= rx_in;
            rx_s2 <= rx_s1;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state     <= S_IDLE;
            clk_count <= 16'd0;
            bit_index <= 3'd0;
            rx_shift  <= 8'd0;
            rx_data   <= 8'd0;
            rx_valid  <= 1'b0;
        end else begin
            rx_valid <= 1'b0;
            case (state)
                S_IDLE: begin
                    if (rx_s2 == 1'b0) begin
                        state     <= S_START;
                        clk_count <= 16'd0;
                    end
                end
                S_START: begin
                    if (clk_count == (CLKS_PER_BIT-1)/2) begin
                        if (rx_s2 == 1'b0) begin
                            clk_count <= 16'd0;
                            bit_index <= 3'd0;
                            state     <= S_DATA;
                        end else
                            state <= S_IDLE;
                    end else
                        clk_count <= clk_count + 16'd1;
                end
                S_DATA: begin
                    if (clk_count == CLKS_PER_BIT-1) begin
                        clk_count           <= 16'd0;
                        rx_shift[bit_index] <= rx_s2;
                        if (bit_index == 3'd7)
                            state <= S_STOP;
                        else
                            bit_index <= bit_index + 3'd1;
                    end else
                        clk_count <= clk_count + 16'd1;
                end
                S_STOP: begin
                    if (clk_count == CLKS_PER_BIT-1) begin
                        rx_data  <= rx_shift;
                        rx_valid <= 1'b1;
                        state    <= S_IDLE;
                    end else
                        clk_count <= clk_count + 16'd1;
                end
                default: state <= S_IDLE;
            endcase
        end
    end
endmodule


//============================================================================
// MODULE 13: COMMAND INTERFACE
//============================================================================
module command_interface (
    input  wire       clk,
    input  wire       rst_n,
    input  wire [7:0] rx_data,
    input  wire       rx_valid,
    output reg  [7:0] tx_data,
    output reg        tx_start,
    input  wire       tx_busy,
    output reg        boot_trigger,
    output reg        hash_trigger,
    output reg        rng_read,
    output reg        zeroize_cmd,
    input  wire       boot_success,
    input  wire       boot_fail,
    input  wire       hash_valid,
    input  wire       tamper_detected,
    input  wire [3:0] boot_state,
    output reg  [7:0] status_out,
    output reg        cmd_valid
);
    localparam CMD_BOOT    = 8'hB0, CMD_HASH    = 8'hA5,
               CMD_STATUS  = 8'h55, CMD_RNG     = 8'hC3,
               CMD_ZEROIZE = 8'hFF;
    localparam RSP_ACK = 8'h06, RSP_NAK = 8'h15;
    localparam [1:0] S_IDLE=2'd0, S_EXEC=2'd1, S_RESP=2'd2;

    reg [1:0] state;
    reg [7:0] current_cmd;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state        <= S_IDLE;
            tx_data      <= 8'd0;
            tx_start     <= 1'b0;
            boot_trigger <= 1'b0;
            hash_trigger <= 1'b0;
            rng_read     <= 1'b0;
            zeroize_cmd  <= 1'b0;
            status_out   <= 8'd0;
            cmd_valid    <= 1'b0;
            current_cmd  <= 8'd0;
        end else begin
            boot_trigger <= 1'b0;
            hash_trigger <= 1'b0;
            rng_read     <= 1'b0;
            zeroize_cmd  <= 1'b0;
            tx_start     <= 1'b0;
            cmd_valid    <= 1'b0;

            case (state)
                S_IDLE: begin
                    if (rx_valid) begin
                        current_cmd <= rx_data;
                        state       <= S_EXEC;
                    end
                end
                S_EXEC: begin
                    cmd_valid <= 1'b1;
                    case (current_cmd)
                        CMD_BOOT:    begin boot_trigger <= 1'b1; tx_data <= RSP_ACK; end
                        CMD_HASH:    begin hash_trigger <= 1'b1; tx_data <= RSP_ACK; end
                        CMD_STATUS:  tx_data <= {4'd0, tamper_detected, boot_fail,
                                                 boot_success, 1'b1};
                        CMD_RNG:     begin rng_read <= 1'b1; tx_data <= RSP_ACK; end
                        CMD_ZEROIZE: begin zeroize_cmd <= 1'b1; tx_data <= RSP_ACK; end
                        default:     tx_data <= RSP_NAK;
                    endcase
                    state <= S_RESP;
                end
                S_RESP: begin
                    if (!tx_busy) begin
                        tx_start <= 1'b1;
                        state    <= S_IDLE;
                    end
                end
                default: state <= S_IDLE;
            endcase
        end
    end
endmodule


//============================================================================
// MODULE 14: HSM TOP-LEVEL (SYNTHESIS TOP MODULE)
//============================================================================
module hsm_top #(
    parameter CLKS_PER_BIT = 87
)(
    input  wire         clk,
    input  wire         rst_n,
    input  wire         uart_rx_pin,
    output wire         uart_tx_pin,
    input  wire         boot_trigger_ext,
    input  wire         tamper_inject,
    input  wire         voltage_alert,
    input  wire         temperature_alert,
    input  wire         clock_glitch,
    output wire         cpu_reset_n,
    output wire         boot_success,
    output wire         boot_fail,
    output wire         alarm,
    output wire         tamper_detected,
    output wire [3:0]   boot_state,
    output wire [255:0] hash_result,
    output wire         hash_valid,
    output wire [31:0]  rng_out,
    output wire         rng_valid
);

    wire [7:0]   uart_rx_data, uart_tx_data;
    wire         uart_rx_valid, uart_tx_start, uart_tx_busy, uart_tx_done;
    wire         cmd_boot, cmd_hash, cmd_rng, cmd_zero;
    wire [7:0]   cmd_status;
    wire         cmd_valid_w;

    wire         sha_start_w;
    wire [511:0] sha_msg_w;
    wire [63:0]  sha_len_w;
    wire [255:0] sha_hash_w;
    wire         sha_valid_w, sha_busy_w;

    wire [5:0]   fw_addr_w;
    wire [31:0]  fw_data_w;

    wire         boot_sha_start;
    wire [511:0] boot_sha_msg;
    wire [63:0]  boot_sha_len;
    wire         sbc_cpu_rst, sbc_boot_ok, sbc_boot_fail;
    wire [3:0]   sbc_state;
    wire         sbc_alarm;

    wire         td_tamper, td_zeroize;
    wire [7:0]   td_status;
    wire [3:0]   td_fail_cnt;

    wire         ks_locked, ks_zeroized;

    wire [31:0]  trng_out;
    wire         trng_valid_w;

    wire boot_trig_combined = boot_trigger_ext | cmd_boot;
    wire boot_active = (sbc_state != 4'd0);

    assign sha_start_w = boot_active ? boot_sha_start : cmd_hash;
    assign sha_msg_w   = boot_active ? boot_sha_msg   : 512'd0;
    assign sha_len_w   = boot_active ? boot_sha_len   : 64'd0;

    assign cpu_reset_n     = sbc_cpu_rst & ~td_tamper;
    assign boot_success    = sbc_boot_ok;
    assign boot_fail       = sbc_boot_fail;
    assign alarm           = sbc_alarm | td_tamper;
    assign tamper_detected = td_tamper;
    assign boot_state      = sbc_state;
    assign hash_result     = sha_hash_w;
    assign hash_valid      = sha_valid_w;
    assign rng_out         = trng_out;
    assign rng_valid       = trng_valid_w;

    uart_rx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_rx (
        .clk(clk), .rst_n(rst_n), .rx_in(uart_rx_pin),
        .rx_data(uart_rx_data), .rx_valid(uart_rx_valid)
    );

    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) u_tx (
        .clk(clk), .rst_n(rst_n), .tx_start(uart_tx_start),
        .tx_data(uart_tx_data), .tx_out(uart_tx_pin),
        .tx_busy(uart_tx_busy), .tx_done(uart_tx_done)
    );

    command_interface u_cmd (
        .clk(clk), .rst_n(rst_n),
        .rx_data(uart_rx_data), .rx_valid(uart_rx_valid),
        .tx_data(uart_tx_data), .tx_start(uart_tx_start),
        .tx_busy(uart_tx_busy),
        .boot_trigger(cmd_boot), .hash_trigger(cmd_hash),
        .rng_read(cmd_rng), .zeroize_cmd(cmd_zero),
        .boot_success(sbc_boot_ok), .boot_fail(sbc_boot_fail),
        .hash_valid(sha_valid_w), .tamper_detected(td_tamper),
        .boot_state(sbc_state), .status_out(cmd_status),
        .cmd_valid(cmd_valid_w)
    );

    sha256_core u_sha256 (
        .clk(clk), .rst_n(rst_n), .start(sha_start_w),
        .msg_in(sha_msg_w), .msg_len_bits(sha_len_w),
        .hash_out(sha_hash_w), .hash_valid(sha_valid_w),
        .busy(sha_busy_w)
    );

    firmware_memory u_fw (
        .clk(clk), .addr(fw_addr_w), .data(fw_data_w),
        .tamper_inject(tamper_inject)
    );

    secure_boot_controller u_sbc (
        .clk(clk), .rst_n(rst_n),
        .boot_trigger(boot_trig_combined),
        .fw_addr(fw_addr_w), .fw_data(fw_data_w),
        .sha_start(boot_sha_start), .sha_msg(boot_sha_msg),
        .sha_msg_len(boot_sha_len),
        .sha_hash(sha_hash_w), .sha_hash_valid(sha_valid_w),
        .sha_busy(sha_busy_w),
        .cpu_reset_n(sbc_cpu_rst), .boot_success(sbc_boot_ok),
        .boot_fail(sbc_boot_fail), .boot_state_out(sbc_state),
        .alarm(sbc_alarm)
    );

    trng u_trng (
        .clk(clk), .rst_n(rst_n), .enable(1'b1),
        .read_ack(cmd_rng), .random_out(trng_out),
        .valid(trng_valid_w)
    );

    secure_key_store u_keys (
        .clk(clk), .rst_n(rst_n),
        .key_write(1'b0), .key_slot(2'd0), .key_data_in(256'd0),
        .key_slot_rd(2'd0), .key_data_out(), .key_valid(),
        .zeroize(td_zeroize | cmd_zero), .lock(1'b0),
        .locked(ks_locked), .zeroized(ks_zeroized)
    );

    tamper_detector u_tamper (
        .clk(clk), .rst_n(rst_n),
        .voltage_alert(voltage_alert),
        .temperature_alert(temperature_alert),
        .clock_glitch(clock_glitch),
        .boot_fail_event(sbc_boot_fail),
        .fail_threshold(4'd3),
        .tamper_detected(td_tamper), .key_zeroize(td_zeroize),
        .tamper_status(td_status), .fail_counter(td_fail_cnt)
    );

endmodule