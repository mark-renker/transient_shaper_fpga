//==============================================================================
// Transient Shaper Core - FPGA Optimized Version
//==============================================================================
// Description: Audio transient shaper with separate attack and sustain control
//              Adapted from Tiny Tapeout ASIC design for Zybo Z7 FPGA
//
// Features:
//   - Dual envelope followers (fast attack, slow sustain)
//   - Independent attack and sustain boost control
//   - Saturation logic to prevent overflow
//   - Fully synchronous design with active-high reset
//
// Author: Mark Renker (original), adapted for FPGA
// Target: Xilinx Zynq-7000 (Zybo Z7-20)
//==============================================================================

module transient_shaper_core #(
    parameter WIDTH = 16,           // Increased to 16-bit for better audio quality
    parameter AUDIO_WIDTH = 16      // Audio input/output width
) (
    input wire                      clk,
    input wire                      rst,            // Active-high synchronous reset
    input wire                      enable,
    input wire [AUDIO_WIDTH-1:0]    audio_in,       // Signed audio input
    input wire                      attack_boost,   // 1 = boost attack
    input wire                      sustain_boost,  // 1 = boost sustain
    output reg [AUDIO_WIDTH-1:0]    audio_out,      // Signed audio output
    output reg [WIDTH-1:0]          fast_env_mon,   // Monitoring outputs
    output reg [WIDTH-1:0]          slow_env_mon
);

    // Internal envelope follower registers
    reg [WIDTH-1:0] fast_env;
    reg [WIDTH-1:0] slow_env;

    // Intermediate calculation signals
    wire [WIDTH-1:0] audio_in_unsigned;
    wire signed [WIDTH:0] attack_contribution;
    wire signed [WIDTH:0] sustain_contribution;
    wire signed [WIDTH+2:0] audio_sum;
    wire signed [AUDIO_WIDTH-1:0] audio_saturated;

    // Convert signed input to unsigned for envelope detection
    assign audio_in_unsigned = audio_in[AUDIO_WIDTH-1] ?
                               (~audio_in[AUDIO_WIDTH-1:0] + 1'b1) :
                               audio_in[AUDIO_WIDTH-1:0];

    // Calculate boost contributions
    assign attack_contribution = attack_boost ? $signed({1'b0, fast_env[WIDTH-1:1]}) : $signed(0);
    assign sustain_contribution = sustain_boost ? $signed({1'b0, slow_env[WIDTH-1:1]}) : $signed(0);

    // Sum all components
    assign audio_sum = $signed({audio_in[AUDIO_WIDTH-1], audio_in}) +
                       attack_contribution +
                       sustain_contribution;

    // Saturation logic
    assign audio_saturated = (audio_sum > $signed({1'b0, {(AUDIO_WIDTH-1){1'b1}}})) ?
                             {1'b0, {(AUDIO_WIDTH-1){1'b1}}} :   // Max positive
                             (audio_sum < $signed({1'b1, {(AUDIO_WIDTH-1){1'b0}}})) ?
                             {1'b1, {(AUDIO_WIDTH-1){1'b0}}} :   // Max negative
                             audio_sum[AUDIO_WIDTH-1:0];         // Within range

    //==========================================================================
    // Fast Envelope Follower (Attack Detection)
    // Time constant: ~75% decay per sample (fast response)
    //==========================================================================
    always @(posedge clk) begin
        if (rst) begin
            fast_env <= {WIDTH{1'b0}};
        end else if (enable) begin
            // fast_env = (fast_env * 3 + audio_in) / 4
            fast_env <= (fast_env + (fast_env << 1) + audio_in_unsigned) >> 2;
        end
    end

    //==========================================================================
    // Slow Envelope Follower (Sustain Detection)
    // Time constant: ~87.5% decay per sample (slow response)
    //==========================================================================
    always @(posedge clk) begin
        if (rst) begin
            slow_env <= {WIDTH{1'b0}};
        end else if (enable) begin
            // slow_env = (slow_env * 7 + audio_in) / 8
            slow_env <= (slow_env + (slow_env << 1) + (slow_env << 2) + audio_in_unsigned) >> 3;
        end
    end

    //==========================================================================
    // Audio Output Processing
    //==========================================================================
    always @(posedge clk) begin
        if (rst) begin
            audio_out <= {AUDIO_WIDTH{1'b0}};
            fast_env_mon <= {WIDTH{1'b0}};
            slow_env_mon <= {WIDTH{1'b0}};
        end else if (enable) begin
            audio_out <= audio_saturated;
            // Monitoring outputs for debugging/visualization
            fast_env_mon <= fast_env;
            slow_env_mon <= slow_env;
        end
    end

endmodule
