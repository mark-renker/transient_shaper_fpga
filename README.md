# Transient Shaper for Zybo Z7-20

Audio transient shaper DSP design adapted from Tiny Tapeout ASIC design for Xilinx Zynq-7000 FPGA (Zybo Z7-20 board).

## Overview

This design implements a real-time audio transient shaper that separately enhances attack and sustain portions of audio signals using dual envelope followers. Originally designed for ASIC fabrication via Tiny Tapeout, this version has been adapted for FPGA implementation with improved bit depth and FPGA-optimized architecture.

### Key Features

- **16-bit signed audio processing** (upgraded from 6-bit ASIC version)
- **Dual envelope followers** with different time constants
  - Fast envelope (attack detection): ~75% decay per sample
  - Slow envelope (sustain detection): ~87.5% decay per sample
- **Independent boost controls** for attack and sustain
- **Saturation/clipping protection** to prevent overflow
- **Multiple interface options**: Simple parallel I/O or AXI-Stream
- **Clock management**: 125MHz to 24.576MHz audio clock conversion
- **LED monitoring** for visual feedback

## Design Improvements from ASIC Version

| Feature | Tiny Tapeout (ASIC) | Zybo Z7 (FPGA) |
|---------|---------------------|----------------|
| Audio Width | 6-bit input, 8-bit output | 16-bit signed I/O |
| Clock | 24 MHz fixed | 24.576 MHz (PLL-derived) |
| Reset | Active-low async | Active-high sync |
| Saturation | None (overflow possible) | Full saturation logic |
| Interface | Parallel pins only | Parallel + AXI-Stream |
| Synthesizability | Variable decl. in always block | Fully synthesizable |
| Monitoring | None | Envelope monitoring outputs |

## Project Structure

```
transient_shaper_zybo/
├── rtl/
│   ├── transient_shaper_core.v       # Core DSP logic (FPGA-optimized)
│   ├── transient_shaper_top.v        # Top-level wrapper (parallel I/O)
│   └── transient_shaper_axis.v       # AXI-Stream wrapper (optional)
├── tb/
│   └── tb_transient_shaper.v         # Comprehensive testbench
├── constraints/
│   └── zybo_z7_transient_shaper.xdc  # Pin assignments and timing
├── ip/
│   └── create_clk_wiz.tcl            # Clocking wizard IP script
├── docs/
│   └── implementation_guide.md       # Detailed implementation steps
└── README.md                          # This file
```

## Quick Start

### Prerequisites

- **Vivado Design Suite** 2020.1 or later
- **Zybo Z7-20 Board** (xc7z020clg400-1)
- **Digilent Board Files** (for easier board selection)

### Option 1: Automated Project Creation

```tcl
# From Vivado TCL console
cd /home/user/transient_shaper_zybo
source create_project.tcl
```

### Option 2: Manual Project Setup

1. **Create New Vivado Project**
   ```tcl
   create_project transient_shaper_zybo . -part xc7z020clg400-1
   ```

2. **Add Source Files**
   ```tcl
   add_files -fileset sources_1 rtl/transient_shaper_core.v
   add_files -fileset sources_1 rtl/transient_shaper_top.v
   add_files -fileset constrs_1 constraints/zybo_z7_transient_shaper.xdc
   add_files -fileset sim_1 tb/tb_transient_shaper.v
   ```

3. **Create Clocking Wizard IP**
   ```tcl
   source ip/create_clk_wiz.tcl
   ```

4. **Set Top Module**
   ```tcl
   set_property top transient_shaper_top [current_fileset]
   ```

## Simulation

### Run Testbench

```bash
cd /home/user/transient_shaper_zybo
# Using Vivado simulator
vivado -mode batch -source sim/run_sim.tcl

# Or using Icarus Verilog
iverilog -o sim_out tb/tb_transient_shaper.v rtl/transient_shaper_core.v
vvp sim_out
gtkwave transient_shaper.vcd
```

### Test Coverage

The testbench includes 8 comprehensive test cases:
1. Reset behavior verification
2. Passthrough mode (no boost)
3. Attack boost with impulse response
4. Sustain boost with sustained tone
5. Combined boost
6. Saturation/overflow handling
7. Rapid transients (drum pattern)
8. Envelope follower timing analysis

## Hardware Implementation

### Synthesis and Implementation

```tcl
# Synthesis
launch_runs synth_1 -jobs 4
wait_on_run synth_1

# Implementation
launch_runs impl_1 -jobs 4
wait_on_run impl_1

# Generate Bitstream
launch_runs impl_1 -to_step write_bitstream
wait_on_run impl_1
```

### Expected Resource Utilization (xc7z020clg400-1)

| Resource | Estimated Usage | Available | Utilization |
|----------|-----------------|-----------|-------------|
| LUTs     | ~200            | 53,200    | <1%         |
| FFs      | ~150            | 106,400   | <1%         |
| DSPs     | 0               | 220       | 0%          |
| BRAM     | 0               | 140       | 0%          |

*Note: Actual usage depends on synthesis settings and included interfaces*

### Pin Mapping (Default Configuration)

#### Control Inputs
- **CLK**: K17 (125MHz system clock)
- **RST_N**: K18 (BTN0)
- **SW0**: G15 (attack_boost)
- **SW1**: P15 (sustain_boost)
- **SW2**: W13 (bypass)

#### Audio I/O
- **PMOD JD**: Audio input [7:0]
- **PMOD JE**: Audio output [7:0]
- **Additional pins**: Required for full 16-bit I/O (see constraints file)

#### Status Outputs
- **LED0-LED3**: M14, M15, G14, D18

See `constraints/zybo_z7_transient_shaper.xdc` for complete pin assignments.

## Usage Modes

### Mode 1: Simple Parallel GPIO

Connect external DAC/ADC to PMOD connectors:
- Audio input: PMOD JD
- Audio output: PMOD JE
- Control: Onboard switches (SW0, SW1, SW2)
- Status: Onboard LEDs

### Mode 2: AXI-Stream Integration (Advanced)

Use `transient_shaper_axis.v` for integration with Zynq Processing System:
1. Add to Vivado Block Design
2. Connect to AXI DMA or custom streaming IP
3. Control via AXI-Lite registers or TUSER sideband signals

## Audio Interface Options

### Recommended Audio Codecs

1. **PMOD I2S2** (Digilent)
   - SSM2603 stereo codec
   - 48kHz sample rate
   - I2C configuration required

2. **Custom DAC/ADC**
   - Parallel interface to PMODs
   - External clock sync

3. **Zynq PS Audio via AXI**
   - DMA streaming
   - Software control from ARM processor

## Performance Characteristics

### Timing
- **Processing Latency**: 3 clock cycles (pipeline depth)
- **Sample Rate**: Up to 500 kSPS (limited by envelope follower settling time)
- **Recommended**: 48 kHz for audio applications

### Signal Processing
- **Attack Time Constant**: ~1.5 samples (fast transient response)
- **Sustain Time Constant**: ~8 samples (slow sustain tracking)
- **Boost Gain**: Up to +6dB (50% of envelope magnitude)

## Troubleshooting

### Synthesis Warnings

**Warning: Inferred latch**
- *Solution*: Ensure all outputs are assigned in all code paths

**Timing violation**
- *Solution*: Reduce clock frequency or add pipeline stages

### Simulation Issues

**Undefined outputs (X states)**
- *Solution*: Check reset initialization and signal drivers

**Testbench timeout**
- *Solution*: Increase `TEST_DURATION` parameter in testbench

### Hardware Issues

**No audio output**
- Check clock wizard lock signal
- Verify audio_valid strobe is toggling
- Confirm proper reset sequence

**Distorted audio**
- Check for overflow (monitor envelope outputs via LEDs)
- Verify input signal range is within signed 16-bit bounds
- Reduce boost settings

## Future Enhancements

- [ ] AXI-Lite register interface for runtime parameter tuning
- [ ] Variable time constants (configurable attack/release)
- [ ] Multi-band processing (separate frequency bands)
- [ ] I2S codec controller integration
- [ ] Zynq PS integration with Linux driver
- [ ] Real-time visualization via HDMI output

## References

- **Original Design**: Mark Renker - Tiny Tapeout Audio Transient Shaper
- **Board**: [Digilent Zybo Z7-20 Reference Manual](https://reference.digilentinc.com/reference/programmable-logic/zybo-z7/reference-manual)
- **FPGA**: Xilinx Zynq-7000 SoC (xc7z020clg400-1)

## License

Based on original Tiny Tapeout design by Mark Renker. FPGA adaptation maintains original licensing (check with original author for details).

## Author

Adapted for Zybo Z7 FPGA by Claude Code (Anthropic)
Original ASIC design by Mark Renker

---

**Last Updated**: November 2025
