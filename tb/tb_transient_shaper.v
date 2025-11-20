//==============================================================================
// Testbench for Transient Shaper Core - Zybo Z7 Version
//==============================================================================
// Description: Comprehensive testbench for transient shaper functionality
//              Tests various audio scenarios including transients, sustained
//              tones, and mixed signals
//
// Test Cases:
//   1. Reset behavior
//   2. Passthrough (no boost)
//   3. Attack boost only
//   4. Sustain boost only
//   5. Combined boost
//   6. Transient detection (impulse response)
//   7. Sustained tone processing
//   8. Overflow/saturation behavior
//
// Author: Adapted for Zybo Z7 FPGA
//==============================================================================

`timescale 1ns / 1ps

module tb_transient_shaper;

    //==========================================================================
    // Parameters
    //==========================================================================
    parameter CLK_PERIOD = 40.69;       // 24.576 MHz audio clock (40.69ns)
    parameter AUDIO_WIDTH = 16;
    parameter TEST_DURATION = 100000;   // 100us test duration

    //==========================================================================
    // DUT Signals
    //==========================================================================
    reg                     clk;
    reg                     rst_n;
    reg                     enable;
    reg  [AUDIO_WIDTH-1:0]  audio_in;
    reg                     attack_boost;
    reg                     sustain_boost;
    wire [AUDIO_WIDTH-1:0]  audio_out;
    wire [15:0]             fast_env_mon;
    wire [15:0]             slow_env_mon;

    //==========================================================================
    // Test Variables
    //==========================================================================
    integer i;
    integer test_num;
    reg [AUDIO_WIDTH-1:0] expected_out;
    reg signed [AUDIO_WIDTH-1:0] audio_signed;

    //==========================================================================
    // Clock Generation
    //==========================================================================
    initial begin
        clk = 0;
        forever #(CLK_PERIOD/2) clk = ~clk;
    end

    //==========================================================================
    // DUT Instantiation
    //==========================================================================
    transient_shaper_core #(
        .WIDTH(16),
        .AUDIO_WIDTH(AUDIO_WIDTH)
    ) dut (
        .clk            (clk),
        .rst            (~rst_n),           // Active-high reset internally
        .enable         (enable),
        .audio_in       (audio_in),
        .attack_boost   (attack_boost),
        .sustain_boost  (sustain_boost),
        .audio_out      (audio_out),
        .fast_env_mon   (fast_env_mon),
        .slow_env_mon   (slow_env_mon)
    );

    //==========================================================================
    // Waveform Dump
    //==========================================================================
    initial begin
        $dumpfile("transient_shaper.vcd");
        $dumpvars(0, tb_transient_shaper);
    end

    //==========================================================================
    // Test Stimulus
    //==========================================================================
    initial begin
        // Initialize signals
        rst_n = 0;
        enable = 0;
        audio_in = 0;
        attack_boost = 0;
        sustain_boost = 0;
        test_num = 0;

        $display("======================================");
        $display("Transient Shaper Testbench Starting");
        $display("======================================");

        // Apply reset
        #(CLK_PERIOD * 10);
        rst_n = 1;
        #(CLK_PERIOD * 5);

        //======================================================================
        // Test 1: Reset Behavior
        //======================================================================
        test_num = 1;
        $display("\nTest %0d: Reset Behavior", test_num);
        rst_n = 0;
        #(CLK_PERIOD * 5);

        if (audio_out === 0 && fast_env_mon === 0 && slow_env_mon === 0) begin
            $display("  [PASS] All outputs reset to zero");
        end else begin
            $display("  [FAIL] Reset failed - audio_out=%0d, fast_env=%0d, slow_env=%0d",
                     audio_out, fast_env_mon, slow_env_mon);
        end

        rst_n = 1;
        enable = 1;
        #(CLK_PERIOD * 10);

        //======================================================================
        // Test 2: Passthrough Mode (No Boost)
        //======================================================================
        test_num = 2;
        $display("\nTest %0d: Passthrough Mode (No Boost)", test_num);
        attack_boost = 0;
        sustain_boost = 0;

        // Apply constant signal
        audio_in = 16'h1000;  // Mid-level positive signal
        #(CLK_PERIOD * 100);

        $display("  Input: %0h, Output: %0h", audio_in, audio_out);
        $display("  Fast envelope: %0h, Slow envelope: %0h", fast_env_mon, slow_env_mon);

        //======================================================================
        // Test 3: Attack Boost Only (Impulse Response)
        //======================================================================
        test_num = 3;
        $display("\nTest %0d: Attack Boost - Impulse Response", test_num);
        attack_boost = 1;
        sustain_boost = 0;

        // Generate impulse
        audio_in = 0;
        #(CLK_PERIOD * 20);
        audio_in = 16'h4000;  // Sharp transient
        #(CLK_PERIOD * 1);
        audio_in = 0;

        // Monitor response for 200 cycles
        for (i = 0; i < 200; i = i + 1) begin
            #(CLK_PERIOD);
            if (i % 20 == 0) begin
                $display("  T=%0d: out=%0h, fast_env=%0h, slow_env=%0h",
                         i, audio_out, fast_env_mon, slow_env_mon);
            end
        end

        //======================================================================
        // Test 4: Sustain Boost Only (Sustained Tone)
        //======================================================================
        test_num = 4;
        $display("\nTest %0d: Sustain Boost - Sustained Tone", test_num);
        attack_boost = 0;
        sustain_boost = 1;

        // Generate sustained tone
        for (i = 0; i < 300; i = i + 1) begin
            audio_signed = $signed(16'h2000) * $sin(2 * 3.14159 * i / 50.0);
            audio_in = audio_signed;
            #(CLK_PERIOD);

            if (i % 50 == 0) begin
                $display("  T=%0d: in=%0h, out=%0h, fast_env=%0h, slow_env=%0h",
                         i, audio_in, audio_out, fast_env_mon, slow_env_mon);
            end
        end

        //======================================================================
        // Test 5: Combined Boost (Attack + Sustain)
        //======================================================================
        test_num = 5;
        $display("\nTest %0d: Combined Boost (Attack + Sustain)", test_num);
        attack_boost = 1;
        sustain_boost = 1;

        // Generate complex signal (impulse followed by decay)
        audio_in = 16'h5000;
        #(CLK_PERIOD);

        for (i = 0; i < 200; i = i + 1) begin
            // Exponential decay
            audio_signed = $signed(16'h5000) * (255 - i) / 255;
            audio_in = audio_signed;
            #(CLK_PERIOD);

            if (i % 25 == 0) begin
                $display("  T=%0d: in=%0h, out=%0h, fast_env=%0h, slow_env=%0h",
                         i, audio_in, audio_out, fast_env_mon, slow_env_mon);
            end
        end

        //======================================================================
        // Test 6: Saturation/Overflow Test
        //======================================================================
        test_num = 6;
        $display("\nTest %0d: Saturation Test (Maximum Input)", test_num);
        attack_boost = 1;
        sustain_boost = 1;

        // Apply maximum positive signal
        audio_in = 16'h7FFF;
        #(CLK_PERIOD * 100);

        $display("  Max positive input: %0h, Output: %0h", audio_in, audio_out);

        if (audio_out[15] == 0) begin
            $display("  [PASS] No overflow - output remains positive");
        end else begin
            $display("  [FAIL] Overflow detected - output became negative");
        end

        // Apply maximum negative signal
        audio_in = 16'h8000;
        #(CLK_PERIOD * 100);

        $display("  Max negative input: %0h, Output: %0h", audio_in, audio_out);

        //======================================================================
        // Test 7: Rapid Transients (Drum-like Pattern)
        //======================================================================
        test_num = 7;
        $display("\nTest %0d: Rapid Transients (Drum Pattern)", test_num);
        attack_boost = 1;
        sustain_boost = 0;

        for (i = 0; i < 500; i = i + 1) begin
            if (i % 100 == 0) begin
                audio_in = 16'h6000;  // Hit
            end else if (i % 100 < 20) begin
                audio_in = audio_in >> 1;  // Decay
            end else begin
                audio_in = 16'h0100;  // Quiet sustain
            end

            #(CLK_PERIOD);

            if (i % 100 == 0 || i % 100 == 50) begin
                $display("  T=%0d: in=%0h, out=%0h, fast_env=%0h",
                         i, audio_in, audio_out, fast_env_mon);
            end
        end

        //======================================================================
        // Test 8: Envelope Follower Timing
        //======================================================================
        test_num = 8;
        $display("\nTest %0d: Envelope Follower Timing Comparison", test_num);
        attack_boost = 0;
        sustain_boost = 0;

        // Step input
        audio_in = 16'h0000;
        #(CLK_PERIOD * 50);
        audio_in = 16'h4000;

        $display("  Time | Fast_Env | Slow_Env | Ratio");
        $display("  -----|----------|----------|-------");

        for (i = 0; i < 150; i = i + 1) begin
            #(CLK_PERIOD);
            if (i % 10 == 0) begin
                $display("  %4d | %8h | %8h | %0.2f",
                         i, fast_env_mon, slow_env_mon,
                         (slow_env_mon > 0) ? (1.0 * fast_env_mon / slow_env_mon) : 0.0);
            end
        end

        //======================================================================
        // Test Complete
        //======================================================================
        #(CLK_PERIOD * 100);
        $display("\n======================================");
        $display("All Tests Completed");
        $display("======================================");
        $finish;
    end

    //==========================================================================
    // Monitoring and Assertions
    //==========================================================================
    always @(posedge clk) begin
        if (enable && rst_n) begin
            // Check for X or Z states
            if (^audio_out === 1'bx || ^fast_env_mon === 1'bx || ^slow_env_mon === 1'bx) begin
                $display("[ERROR] Unknown state detected at time %0t", $time);
                $display("  audio_out=%0h, fast_env=%0h, slow_env=%0h",
                         audio_out, fast_env_mon, slow_env_mon);
            end
        end
    end

    //==========================================================================
    // Timeout Watchdog
    //==========================================================================
    initial begin
        #(TEST_DURATION);
        $display("[WARNING] Testbench timeout after %0t ns", TEST_DURATION);
        $finish;
    end

endmodule
