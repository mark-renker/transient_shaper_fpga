//==============================================================================
// Transient Shaper AXI-Stream Wrapper
//==============================================================================
// Description: AXI4-Stream interface wrapper for transient shaper
//              Enables integration with Zynq PS via DMA or custom IP
//
// AXI-Stream Configuration:
//   - TDATA width: 32 bits (16-bit audio + 16-bit padding/control)
//   - Supports backpressure (TREADY/TVALID handshake)
//   - Single sample per transfer
//
// Control Method:
//   - Option 1: Use TUSER bits for per-sample control
//   - Option 2: Use AXI-Lite register interface (future enhancement)
//
// Author: Adapted for Zybo Z7 FPGA
//==============================================================================

module transient_shaper_axis #(
    parameter AUDIO_WIDTH = 16,
    parameter AXIS_DATA_WIDTH = 32
) (
    // Clock and Reset
    input wire                          aclk,
    input wire                          aresetn,        // Active-low reset

    // AXI-Stream Slave (Input)
    input wire [AXIS_DATA_WIDTH-1:0]    s_axis_tdata,
    input wire [1:0]                    s_axis_tuser,   // [0]=attack, [1]=sustain
    input wire                          s_axis_tvalid,
    output wire                         s_axis_tready,

    // AXI-Stream Master (Output)
    output wire [AXIS_DATA_WIDTH-1:0]   m_axis_tdata,
    output wire [1:0]                   m_axis_tuser,   // Pass-through
    output wire                         m_axis_tvalid,
    input wire                          m_axis_tready,

    // Configuration Interface (static or from AXI-Lite)
    input wire                          cfg_bypass,
    input wire                          cfg_attack_boost_override,
    input wire                          cfg_sustain_boost_override,
    input wire                          cfg_use_tuser           // 1=use TUSER, 0=use cfg overrides
);

    //==========================================================================
    // Internal Signals
    //==========================================================================
    wire rst_sync;
    wire [AUDIO_WIDTH-1:0] audio_in;
    wire [AUDIO_WIDTH-1:0] audio_out;
    wire attack_boost_sel;
    wire sustain_boost_sel;

    // Pipeline registers for timing closure
    reg [AXIS_DATA_WIDTH-1:0] s_axis_tdata_reg;
    reg [1:0] s_axis_tuser_reg;
    reg s_axis_tvalid_reg;
    reg m_axis_tvalid_reg;

    //==========================================================================
    // Reset Synchronizer
    //==========================================================================
    reg [2:0] rst_sync_chain;

    always @(posedge aclk or negedge aresetn) begin
        if (!aresetn)
            rst_sync_chain <= 3'b111;
        else
            rst_sync_chain <= {rst_sync_chain[1:0], 1'b0};
    end

    assign rst_sync = rst_sync_chain[2];

    //==========================================================================
    // Input Stage - AXI-Stream to Parallel
    //==========================================================================
    // Extract audio data from lower 16 bits of TDATA
    assign audio_in = s_axis_tdata[AUDIO_WIDTH-1:0];

    // Control signal selection: TUSER or static config
    assign attack_boost_sel = cfg_use_tuser ? s_axis_tuser[0] : cfg_attack_boost_override;
    assign sustain_boost_sel = cfg_use_tuser ? s_axis_tuser[1] : cfg_sustain_boost_override;

    // Ready when downstream is ready or bypass is active
    assign s_axis_tready = m_axis_tready | cfg_bypass;

    //==========================================================================
    // Transient Shaper Core
    //==========================================================================
    wire [15:0] fast_env_mon, slow_env_mon;

    transient_shaper_core #(
        .WIDTH(16),
        .AUDIO_WIDTH(AUDIO_WIDTH)
    ) shaper_core (
        .clk            (aclk),
        .rst            (rst_sync),
        .enable         (s_axis_tvalid & s_axis_tready),
        .audio_in       (audio_in),
        .attack_boost   (attack_boost_sel),
        .sustain_boost  (sustain_boost_sel),
        .audio_out      (audio_out),
        .fast_env_mon   (fast_env_mon),
        .slow_env_mon   (slow_env_mon)
    );

    //==========================================================================
    // Output Stage - Parallel to AXI-Stream
    //==========================================================================
    // Pipeline for timing
    always @(posedge aclk) begin
        if (rst_sync) begin
            s_axis_tdata_reg <= {AXIS_DATA_WIDTH{1'b0}};
            s_axis_tuser_reg <= 2'b00;
            s_axis_tvalid_reg <= 1'b0;
            m_axis_tvalid_reg <= 1'b0;
        end else begin
            // Stage 1: Register inputs
            if (s_axis_tready) begin
                s_axis_tdata_reg <= s_axis_tdata;
                s_axis_tuser_reg <= s_axis_tuser;
                s_axis_tvalid_reg <= s_axis_tvalid;
            end

            // Stage 2: Output valid (delayed by processing latency)
            if (m_axis_tready || !m_axis_tvalid_reg)
                m_axis_tvalid_reg <= s_axis_tvalid_reg;
        end
    end

    // Pack output data (processed audio + envelope monitors)
    assign m_axis_tdata = cfg_bypass ?
                          s_axis_tdata_reg :
                          {fast_env_mon[15:8], slow_env_mon[15:8], audio_out};

    assign m_axis_tuser = s_axis_tuser_reg;  // Pass-through control bits
    assign m_axis_tvalid = m_axis_tvalid_reg;

endmodule
