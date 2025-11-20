# Implementation Guide: Transient Shaper on Zybo Z7-20

## Table of Contents
1. [Hardware Setup](#hardware-setup)
2. [Project Creation](#project-creation)
3. [Simulation](#simulation)
4. [Synthesis and Implementation](#synthesis-and-implementation)
5. [Hardware Testing](#hardware-testing)
6. [Advanced Integration](#advanced-integration)
7. [Troubleshooting](#troubleshooting)

---

## 1. Hardware Setup

### Required Hardware
- **Zybo Z7-20 Board** (xc7z020clg400-1)
- **USB cable** (for programming and power)
- **Audio Interface** (choose one):
  - Option A: PMOD I2S2 (recommended for full audio path)
  - Option B: Custom DAC/ADC on PMOD JD/JE
  - Option C: Logic analyzer for initial testing

### Board Connections
```
Zybo Z7-20 Layout:
┌────────────────────────────────────┐
│  [USB]              [HDMI]    [PWR]│
│                                    │
│  SW0 SW1 SW2 SW3   LED0-3         │
│  [□] [□] [□] [□]   (●●●●)         │
│                                    │
│  BTN0-3            PMOD JE         │
│  [○][○][○][○]     [========]      │
│                                    │
│                    PMOD JD         │
│                   [========]       │
│                                    │
└────────────────────────────────────┘
```

#### Default Pin Assignments
- **BTN0 (K18)**: System reset
- **SW0 (G15)**: Attack boost enable
- **SW1 (P15)**: Sustain boost enable
- **SW2 (W13)**: Bypass mode
- **LED0-3**: Status indicators

---

## 2. Project Creation

### Method A: Automated (Recommended)

```bash
cd /home/user/transient_shaper_zybo

# Launch Vivado and create project
vivado -mode tcl -source create_project.tcl

# Or from Vivado TCL console:
# source /home/user/transient_shaper_zybo/create_project.tcl
```

This will:
1. Create new Vivado project
2. Add all source files
3. Configure constraints
4. Create clocking wizard IP
5. Set compile order

### Method B: Manual Creation

#### Step 1: Create New Project
```tcl
# Start Vivado
vivado

# In TCL Console:
cd /home/user/transient_shaper_zybo
create_project transient_shaper_zybo . -part xc7z020clg400-1 -force

# Optional: Set board part (if Digilent board files installed)
set_property board_part digilentinc.com:zybo-z7-20:part0:1.0 [current_project]
```

#### Step 2: Add Sources
```tcl
# Add RTL files
add_files -fileset sources_1 {
    rtl/transient_shaper_core.v
    rtl/transient_shaper_top.v
}

# Add constraints
add_files -fileset constrs_1 constraints/zybo_z7_transient_shaper.xdc

# Add testbench
add_files -fileset sim_1 tb/tb_transient_shaper.v

# Set top modules
set_property top transient_shaper_top [current_fileset]
set_property top tb_transient_shaper [get_filesets sim_1]

# Update compile order
update_compile_order -fileset sources_1
```

#### Step 3: Create Clocking Wizard IP

**Option 3A: Using TCL Script**
```tcl
source ip/create_clk_wiz.tcl
```

**Option 3B: Using IP Catalog**
1. Open IP Catalog (Window → IP Catalog)
2. Search for "Clocking Wizard"
3. Double-click to open customization
4. Configure as follows:
   - **Input Clock**: 125.000 MHz (single-ended)
   - **Output Clock 1**: 24.576 MHz
   - **Reset Type**: Active Low
   - **Enable locked output**: Yes
5. Click Generate

#### Step 4: Instantiate Clocking Wizard

Modify `rtl/transient_shaper_top.v` to include clocking wizard:

```verilog
// Add after module declaration
wire audio_clk;
wire clk_locked;

// Instantiate clocking wizard
audio_clk_wiz audio_clk_wiz_inst (
    .clk_out1   (audio_clk),
    .resetn     (rst_n),
    .locked     (clk_locked),
    .clk_in1    (clk)
);

// Use audio_clk for shaper_core instead of clk
```

---

## 3. Simulation

### Run Behavioral Simulation

#### Method A: Vivado GUI
1. Click **Run Simulation** → **Run Behavioral Simulation**
2. Wait for simulation to complete (~100µs runtime)
3. View waveforms in simulation window

#### Method B: TCL Command
```tcl
launch_simulation
run all
```

#### Method C: External Simulator (Icarus Verilog)
```bash
cd /home/user/transient_shaper_zybo

# Compile
iverilog -o sim_out \
    -I rtl \
    tb/tb_transient_shaper.v \
    rtl/transient_shaper_core.v

# Run simulation
vvp sim_out

# View waveforms
gtkwave transient_shaper.vcd &
```

### Verify Test Results

Expected console output:
```
======================================
Transient Shaper Testbench Starting
======================================

Test 1: Reset Behavior
  [PASS] All outputs reset to zero

Test 2: Passthrough Mode (No Boost)
  Input: 1000, Output: 1000
  ...

Test 3: Attack Boost - Impulse Response
  T=0: out=0000, fast_env=0000, slow_env=0000
  T=20: out=2500, fast_env=1800, slow_env=0400
  ...

All Tests Completed
```

### Key Waveforms to Check
1. **Reset behavior**: All signals clear on reset
2. **Envelope followers**: fast_env responds quicker than slow_env
3. **Attack boost**: Output increases during transients
4. **Saturation**: No overflow at maximum input

---

## 4. Synthesis and Implementation

### Step-by-Step Flow

#### 4.1 Run Synthesis
```tcl
# Start synthesis
launch_runs synth_1 -jobs 4
wait_on_run synth_1

# Check results
open_run synth_1
report_utilization -file utilization_synth.txt
report_timing_summary -file timing_synth.txt
```

**Expected Resource Usage:**
```
+-------------------------+------+-------+------------+
| Site Type               | Used | Avail | Utilization|
+-------------------------+------+-------+------------+
| Slice LUTs             | ~200 | 53200 | 0.38%      |
| Slice Registers        | ~150 | 106400| 0.14%      |
| DSP48s                 | 0    | 220   | 0.00%      |
| Block RAM Tiles        | 0    | 140   | 0.00%      |
+-------------------------+------+-------+------------+
```

#### 4.2 Review Synthesis Warnings
```tcl
# Check for critical warnings
set critical_warnings [get_msg_config -severity {CRITICAL WARNING} -count]
puts "Critical Warnings: $critical_warnings"

# Review timing (should meet timing at 24.576 MHz)
report_timing -delay_type min_max -max_paths 10
```

**Common Warnings (Safe to Ignore):**
- `[Synth 8-3331] design has unconnected port` (unused PMOD pins)
- `[Synth 8-327] inferring latch` (only if properly initialized)

#### 4.3 Run Implementation
```tcl
# Start implementation
launch_runs impl_1 -jobs 4
wait_on_run impl_1

# Open implemented design
open_run impl_1

# Generate reports
report_utilization -hierarchical -file utilization_impl.txt
report_timing_summary -file timing_impl.txt
report_power -file power_impl.txt
```

#### 4.4 Timing Closure

Check timing report:
```tcl
report_timing_summary -delay_type min_max -max_paths 100
```

**Expected Results:**
- **WNS (Worst Negative Slack)**: > 0 ns (positive = timing met)
- **TNS (Total Negative Slack)**: 0 ns
- **WHS (Worst Hold Slack)**: > 0 ns

If timing fails:
```tcl
# Option 1: Reduce clock frequency
# Edit constraints/zybo_z7_transient_shaper.xdc
# Change: create_clock -period 8.000 to -period 10.000 (100MHz)

# Option 2: Add pipeline registers
# Edit rtl/transient_shaper_core.v and add register stages

# Option 3: Adjust synthesis strategy
set_property strategy {Flow_PerfOptimized_high} [get_runs synth_1]
reset_run synth_1
launch_runs synth_1
```

#### 4.5 Generate Bitstream
```tcl
# Generate bitstream
launch_runs impl_1 -to_step write_bitstream
wait_on_run impl_1

# Bitstream location
puts "Bitstream: [get_property DIRECTORY [current_run]]/transient_shaper_top.bit"
```

---

## 5. Hardware Testing

### 5.1 Program FPGA

#### Method A: Vivado Hardware Manager
1. Connect Zybo Z7-20 via USB
2. Power on board (ensure jumper set to USB power)
3. Open Hardware Manager: **Flow** → **Open Hardware Manager**
4. Click **Auto Connect**
5. Right-click on device → **Program Device**
6. Select `transient_shaper_top.bit`
7. Click **Program**

#### Method B: TCL Command
```tcl
# Open hardware manager
open_hw_manager
connect_hw_server
open_hw_target

# Program device
set_property PROGRAM.FILE {./transient_shaper_zybo.runs/impl_1/transient_shaper_top.bit} [current_hw_device]
program_hw_devices [current_hw_device]
```

### 5.2 Initial Functional Test (No Audio)

**Test 1: LED Response**
1. Press BTN0 (reset) - all LEDs should turn off briefly
2. Toggle SW0 (attack_boost) - LED0 should toggle
3. Toggle SW1 (sustain_boost) - LED1 should toggle
4. Observe LED2/LED3 for envelope activity

**Test 2: Clock Lock (using ILA - optional)**
```tcl
# Add Integrated Logic Analyzer (ILA) to monitor clk_locked signal
create_ip -name ila -module_name ila_0
set_property -dict [list CONFIG.C_NUM_OF_PROBES {1}] [get_ips ila_0]
```

### 5.3 Audio Loopback Test

**Setup: Simple Loopback (Bypass Mode)**
1. Enable bypass mode (SW2 = ON)
2. Connect audio source to PMOD JD
3. Connect speaker/scope to PMOD JE
4. Verify input signal passes through unchanged

**Test: Attack Boost**
1. Disable bypass (SW2 = OFF)
2. Enable attack boost (SW0 = ON)
3. Play drum sample or impulse
4. Observe increased amplitude on transients (LED2 should light)

**Test: Sustain Boost**
1. Enable sustain boost (SW1 = ON)
2. Play sustained tone (e.g., organ note)
3. Observe increased amplitude during sustain (LED3 should light)

### 5.4 Using Logic Analyzer

Monitor signals with logic analyzer:
- Connect to PMOD pins
- Trigger on `audio_valid` rising edge
- Capture: `audio_in[7:0]`, `audio_out[7:0]`, control signals

---

## 6. Advanced Integration

### Option 1: AXI-Stream Integration

For integration with Zynq PS and DMA:

1. **Use AXI-Stream Wrapper**
```tcl
# Add AXI-Stream version to project
add_files -fileset sources_1 rtl/transient_shaper_axis.v
set_property top transient_shaper_axis [current_fileset]
```

2. **Create Block Design**
```tcl
create_bd_design "system"

# Add Zynq PS
create_bd_cell -type ip -vlnv xilinx.com:ip:processing_system7 processing_system7_0

# Add transient shaper as custom IP
# Tools → Create and Package New IP → Import existing RTL

# Add AXI DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma axi_dma_0

# Connect streams
connect_bd_intf_net [get_bd_intf_pins axi_dma_0/M_AXIS_MM2S] \
                    [get_bd_intf_pins transient_shaper_0/s_axis]
connect_bd_intf_net [get_bd_intf_pins transient_shaper_0/m_axis] \
                    [get_bd_intf_pins axi_dma_0/S_AXIS_S2MM]
```

3. **Software Control (Linux/Bare-metal)**
```c
// Example bare-metal code
#include "xaxidma.h"

XAxiDma dma_inst;
XAxiDma_Config *dma_config;

// Initialize DMA
dma_config = XAxiDma_LookupConfig(XPAR_AXI_DMA_0_DEVICE_ID);
XAxiDma_CfgInitialize(&dma_inst, dma_config);

// Transfer audio buffer
XAxiDma_SimpleTransfer(&dma_inst, (u32)audio_buffer, BUFFER_SIZE,
                       XAXIDMA_DMA_TO_DEVICE);
```

### Option 2: I2S Audio Codec Integration

**Recommended Codec: SSM2603 (on PMOD I2S2)**

1. Add I2S controller IP
2. Connect I2S to transient shaper
3. Configure codec via I2C:
   - Sample rate: 48 kHz
   - Bit depth: 16-bit
   - Format: I2S

Example I2C configuration (address 0x1A):
```
0x00: 0x17  // Left line input volume
0x02: 0x17  // Right line input volume
0x04: 0x79  // Analogue audio path control
0x06: 0x00  // Digital audio path control
0x08: 0x00  // Power management
0x0A: 0x02  // Digital interface format (I2S)
0x0C: 0x00  // Sampling control (48kHz)
0x0E: 0x01  // Active control
```

---

## 7. Troubleshooting

### Synthesis Errors

**Error: Cannot find module 'audio_clk_wiz'**
```
Solution: Generate clocking wizard IP first
  source ip/create_clk_wiz.tcl
```

**Error: Port width mismatch**
```
Solution: Check audio_in/audio_out width in top module matches core
  parameter AUDIO_WIDTH should be consistent across hierarchy
```

### Implementation Issues

**Timing violation (negative slack)**
```
Solutions:
1. Check clock constraints are properly defined
2. Reduce clock frequency
3. Add pipeline stages in critical paths
4. Use BUFG for clock distribution
```

**High resource usage**
```
Check:
1. Are DSP slices being inferred? (Should be 0)
2. Synthesis strategy - try Flow_AreaOptimized_high
3. Remove unused logic (e.g., AXI-Stream wrapper if not used)
```

### Hardware Testing Issues

**LEDs not responding**
```
Check:
1. FPGA properly programmed (DONE LED lit)
2. Clock wizard locked signal high
3. Reset button (BTN0) released
4. Power supply adequate (2A minimum)
```

**No audio output**
```
Check:
1. audio_valid signal toggling (use ILA or external scope)
2. Clock frequency correct (24.576 MHz)
3. Pin assignments match physical connections
4. Audio codec properly configured (if using I2S)
```

**Distorted audio**
```
Check:
1. Input signal range (must be signed 16-bit)
2. Saturation logic functioning
3. Clock jitter (use clean clock source)
4. Boost settings (reduce if clipping)
```

### Debug Techniques

**Add Integrated Logic Analyzer (ILA)**
```tcl
# Insert ILA IP
create_ip -name ila -module_name ila_0
set_property -dict [list \
    CONFIG.C_NUM_OF_PROBES {6} \
    CONFIG.C_DATA_DEPTH {4096} \
] [get_ips ila_0]

# Instantiate in RTL and connect signals to probe
```

**Virtual I/O (VIO) for Runtime Control**
```tcl
# Create VIO for switch control without physical switches
create_ip -name vio -module_name vio_0
set_property -dict [list \
    CONFIG.C_NUM_PROBE_OUT {3} \
] [get_ips vio_0]

# Connect to attack_boost, sustain_boost, bypass
```

---

## Next Steps

1. **Verify simulation passes all tests**
2. **Synthesize and check resource usage**
3. **Implement and verify timing closure**
4. **Program FPGA and test LED response**
5. **Connect audio interface and test audio processing**
6. **Optimize parameters for your specific application**

For questions or issues, refer to:
- Main README.md
- Xilinx Vivado documentation
- Zybo Z7-20 reference manual

---

**Document Version**: 1.0
**Last Updated**: November 2025
