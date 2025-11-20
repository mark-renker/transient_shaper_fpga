//==============================================================================
// Transient Shaper Top Module - Zybo Z7 Version
//==============================================================================
// Description: Top-level wrapper for transient shaper on Zybo Z7
//              Simple parallel I/O interface for GPIO or PMOD connections
//
// I/O Configuration:
//   - 16-bit signed audio input/output
//   - 2 control bits for attack/sustain boost
//   - Optional LED indicators for monitoring
//
// Clock Domain: Single clock domain (audio_clk)
//               Use external PLL/MMCM to generate from 125MHz system clock
//
// Author: Adapted for Zybo Z7 FPGA
// Target: xc7z020clg400-1
//==============================================================================

module transient_shaper_top #(
    parameter AUDIO_WIDTH = 16
) (
    // Clock and Reset
    input wire                      clk,            // Audio clock (24MHz or 48MHz)
    input wire                      rst_n,          // Active-low reset (Zybo Z7 BTN0)

    // Audio Interface (Parallel)
    input wire [AUDIO_WIDTH-1:0]    audio_in,       // Signed audio input
    input wire                      audio_valid,    // Input valid strobe
    output wire [AUDIO_WIDTH-1:0]   audio_out,      // Signed audio output
    output wire                     audio_ready,    // Output valid strobe

    // Control Interface
    input wire                      attack_boost,   // Attack boost enable (SW0)
    input wire                      sustain_boost,  // Sustain boost enable (SW1)
    input wire                      bypass,         // Bypass processing (SW2)

    // Monitoring Interface (optional LEDs)
    output wire [3:0]               led             // Status LEDs
);

    //==========================================================================
    // Internal Signals
    //==========================================================================
    wire rst_sync;
    wire [AUDIO_WIDTH-1:0] processed_audio;
    wire [15:0] fast_env;
    wire [15:0] slow_env;

    //==========================================================================
    // Reset Synchronizer (convert active-low to active-high)
    //==========================================================================
    reg [2:0] rst_sync_chain;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            rst_sync_chain <= 3'b111;
        else
            rst_sync_chain <= {rst_sync_chain[1:0], 1'b0};
    end

    assign rst_sync = rst_sync_chain[2];

    //==========================================================================
    // Transient Shaper Core Instance
    //==========================================================================
    transient_shaper_core #(
        .WIDTH(16),
        .AUDIO_WIDTH(AUDIO_WIDTH)
    ) shaper_core (
        .clk            (clk),
        .rst            (rst_sync),
        .enable         (audio_valid),
        .audio_in       (audio_in),
        .attack_boost   (attack_boost),
        .sustain_boost  (sustain_boost),
        .audio_out      (processed_audio),
        .fast_env_mon   (fast_env),
        .slow_env_mon   (slow_env)
    );

    //==========================================================================
    // Bypass Mux
    //==========================================================================
    assign audio_out = bypass ? audio_in : processed_audio;
    assign audio_ready = audio_valid;  // Combinatorial passthrough (1 cycle latency in core)

    //==========================================================================
    // LED Indicators
    //==========================================================================
    // LED[0]: Attack boost active
    // LED[1]: Sustain boost active
    // LED[2]: Fast envelope activity (upper bit)
    // LED[3]: Slow envelope activity (upper bit)

    assign led[0] = attack_boost;
    assign led[1] = sustain_boost;
    assign led[2] = fast_env[15];  // Indicates strong transient
    assign led[3] = slow_env[15];  // Indicates sustained signal

endmodule
