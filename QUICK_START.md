# Quick Start Guide - Transient Shaper on Zybo Z7

## 5-Minute Setup

### 1. Create Vivado Project
```bash
cd /home/user/transient_shaper_zybo
vivado -mode tcl -source create_project.tcl
```

### 2. Run Simulation
```tcl
launch_simulation
run all
```
Expected: 8 tests pass, no errors

### 3. Build Bitstream
```tcl
launch_runs synth_1 -jobs 4
wait_on_run synth_1
launch_runs impl_1 -to_step write_bitstream -jobs 4
wait_on_run impl_1
```

### 4. Program FPGA
1. Connect Zybo Z7-20 via USB
2. Power on board
3. In Vivado: **Flow** → **Open Hardware Manager** → **Auto Connect**
4. Right-click device → **Program Device** → Select `.bit` file

### 5. Test Hardware
- Press **BTN0** (reset)
- Toggle **SW0** (attack boost) → LED0 should follow
- Toggle **SW1** (sustain boost) → LED1 should follow
- Feed audio signal to **PMOD JD**
- Monitor output on **PMOD JE**

---

## Pin Quick Reference

| Function | Pin | Board Component |
|----------|-----|-----------------|
| System Clock | K17 | 125 MHz Oscillator |
| Reset | K18 | BTN0 |
| Attack Boost | G15 | SW0 |
| Sustain Boost | P15 | SW1 |
| Bypass | W13 | SW2 |
| Status LEDs | M14, M15, G14, D18 | LED0-3 |
| Audio Input | PMOD JD | Pins T14-V18 |
| Audio Output | PMOD JE | Pins V12-Y17 |

---

## Key Parameters

```verilog
parameter AUDIO_WIDTH = 16;          // 16-bit signed audio
parameter AUDIO_CLOCK = 24.576 MHz;  // 48kHz × 512
parameter FAST_DECAY = 0.75;         // Attack envelope
parameter SLOW_DECAY = 0.875;        // Sustain envelope
parameter BOOST_GAIN = 0.5;          // +6dB max boost
```

---

## Troubleshooting

| Problem | Solution |
|---------|----------|
| Synthesis fails | Generate clocking wizard IP: `source ip/create_clk_wiz.tcl` |
| Timing violation | Reduce clock freq in XDC: `create_clock -period 10.000` |
| LEDs don't respond | Check FPGA programmed (DONE LED lit), press reset |
| No audio output | Verify `audio_valid` toggling, check pin connections |

---

## File Structure

```
transient_shaper_zybo/
├── rtl/                    ← HDL source files
├── tb/                     ← Testbench
├── constraints/            ← XDC pin/timing constraints
├── ip/                     ← Clocking wizard script
├── docs/                   ← Detailed documentation
├── README.md              ← Full documentation
├── QUICK_START.md         ← This file
└── create_project.tcl     ← Automated setup
```

---

## Command Cheat Sheet

### Vivado TCL Commands
```tcl
# Create project
source create_project.tcl

# Simulation
launch_simulation
run all

# Synthesis
launch_runs synth_1
wait_on_run synth_1
open_run synth_1

# Implementation
launch_runs impl_1
wait_on_run impl_1
open_run impl_1

# Bitstream
launch_runs impl_1 -to_step write_bitstream

# Hardware
open_hw_manager
connect_hw_server
program_hw_devices [current_hw_device]
```

### External Simulation (Icarus Verilog)
```bash
iverilog -o sim tb/tb_transient_shaper.v rtl/transient_shaper_core.v
vvp sim
gtkwave transient_shaper.vcd
```

---

## Expected Results

### Synthesis
- **LUTs**: ~200 (0.35% of xc7z020)
- **FFs**: ~150 (0.13% of xc7z020)
- **DSPs**: 0
- **BRAM**: 0
- **Fmax**: >300 MHz (audio clock is 24.576 MHz)

### Timing
- **WNS**: >30 ns (positive slack)
- **WHS**: >0 ns (no hold violations)

### Power
- **Design only**: ~50 mW
- **Full board**: ~2-3 W

---

## Next Steps

1. ✅ Verify LED response
2. 🔲 Connect audio interface (PMOD I2S2 or custom DAC/ADC)
3. 🔲 Test with real audio signals
4. 🔲 Tune envelope time constants
5. 🔲 Explore AXI-Stream integration (advanced)

---

## Additional Resources

- **Full Documentation**: `README.md`
- **Implementation Guide**: `docs/implementation_guide.md`
- **Design Comparison**: `docs/design_comparison.md`
- **Zybo Z7 Manual**: https://reference.digilentinc.com/zybo-z7
- **Xilinx Forums**: https://support.xilinx.com

---

**Quick help**: Open `README.md` for comprehensive documentation
