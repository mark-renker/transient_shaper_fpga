##==============================================================================
## Zybo Z7-20 Constraints for Transient Shaper
##==============================================================================
## Device: xc7z020clg400-1
## Board: Digilent Zybo Z7-20
##
## This file contains pin assignments and timing constraints for the
## transient shaper audio DSP design on Zybo Z7-20 FPGA board
##==============================================================================

##==============================================================================
## Clock Constraints
##==============================================================================
## System Clock (125 MHz oscillator)
set_property -dict {PACKAGE_PIN K17 IOSTANDARD LVCMOS33} [get_ports clk]
create_clock -period 8.000 -name sys_clk_pin -waveform {0.000 4.000} -add [get_ports clk]

## Audio Clock (derived from clocking wizard - 24.576 MHz)
## This constraint is applied to the output of the clocking wizard IP
create_generated_clock -name audio_clk -source [get_pins audio_clk_wiz_inst/clk_in1] \
                       -multiply_by 12288 -divide_by 62500 [get_pins audio_clk_wiz_inst/clk_out1]

##==============================================================================
## Reset and Control Signals
##==============================================================================
## BTN0 - System Reset (active-low)
set_property -dict {PACKAGE_PIN K18 IOSTANDARD LVCMOS33} [get_ports rst_n]

## Switches for Control
set_property -dict {PACKAGE_PIN G15 IOSTANDARD LVCMOS33} [get_ports attack_boost]
set_property -dict {PACKAGE_PIN P15 IOSTANDARD LVCMOS33} [get_ports sustain_boost]
set_property -dict {PACKAGE_PIN W13 IOSTANDARD LVCMOS33} [get_ports bypass]
# set_property -dict {PACKAGE_PIN T16 IOSTANDARD LVCMOS33} [get_ports enable]

##==============================================================================
## LED Outputs - Status Indicators
##==============================================================================
set_property -dict {PACKAGE_PIN M14 IOSTANDARD LVCMOS33} [get_ports {led[0]}]
set_property -dict {PACKAGE_PIN M15 IOSTANDARD LVCMOS33} [get_ports {led[1]}]
set_property -dict {PACKAGE_PIN G14 IOSTANDARD LVCMOS33} [get_ports {led[2]}]
set_property -dict {PACKAGE_PIN D18 IOSTANDARD LVCMOS33} [get_ports {led[3]}]

##==============================================================================
## PMOD JE - Audio I/O Interface (Upper Row)
##==============================================================================
## Configuration: 16-bit parallel audio + control signals
## Pin mapping:
##   JE1-JE4 (Upper row): audio_in[3:0] or audio_out[3:0]
##   JE7-JE10 (Lower row): audio_in[7:4] or audio_out[7:4]
##
## For full 16-bit audio, use both PMOD JE and PMOD JD

## PMOD JE Upper Row (audio_out[3:0])
set_property -dict {PACKAGE_PIN V12 IOSTANDARD LVCMOS33} [get_ports {audio_out[0]}]
set_property -dict {PACKAGE_PIN W16 IOSTANDARD LVCMOS33} [get_ports {audio_out[1]}]
set_property -dict {PACKAGE_PIN J15 IOSTANDARD LVCMOS33} [get_ports {audio_out[2]}]
set_property -dict {PACKAGE_PIN H15 IOSTANDARD LVCMOS33} [get_ports {audio_out[3]}]

## PMOD JE Lower Row (audio_out[7:4])
set_property -dict {PACKAGE_PIN V13 IOSTANDARD LVCMOS33} [get_ports {audio_out[4]}]
set_property -dict {PACKAGE_PIN U17 IOSTANDARD LVCMOS33} [get_ports {audio_out[5]}]
set_property -dict {PACKAGE_PIN T17 IOSTANDARD LVCMOS33} [get_ports {audio_out[6]}]
set_property -dict {PACKAGE_PIN Y17 IOSTANDARD LVCMOS33} [get_ports {audio_out[7]}]

##==============================================================================
## PMOD JD - Audio Input (16-bit)
##==============================================================================
## PMOD JD Upper Row (audio_in[3:0])
set_property -dict {PACKAGE_PIN T14 IOSTANDARD LVCMOS33} [get_ports {audio_in[0]}]
set_property -dict {PACKAGE_PIN T15 IOSTANDARD LVCMOS33} [get_ports {audio_in[1]}]
set_property -dict {PACKAGE_PIN P14 IOSTANDARD LVCMOS33} [get_ports {audio_in[2]}]
set_property -dict {PACKAGE_PIN R14 IOSTANDARD LVCMOS33} [get_ports {audio_in[3]}]

## PMOD JD Lower Row (audio_in[7:4])
set_property -dict {PACKAGE_PIN U14 IOSTANDARD LVCMOS33} [get_ports {audio_in[4]}]
set_property -dict {PACKAGE_PIN U15 IOSTANDARD LVCMOS33} [get_ports {audio_in[5]}]
set_property -dict {PACKAGE_PIN V17 IOSTANDARD LVCMOS33} [get_ports {audio_in[6]}]
set_property -dict {PACKAGE_PIN V18 IOSTANDARD LVCMOS33} [get_ports {audio_in[7]}]

## Additional bits for full 16-bit (use adjacent PMOD or GPIO)
## NOTE: These assignments are examples - adjust based on your board configuration
# set_property -dict {PACKAGE_PIN ... IOSTANDARD LVCMOS33} [get_ports {audio_in[8]}]
# set_property -dict {PACKAGE_PIN ... IOSTANDARD LVCMOS33} [get_ports {audio_in[9]}]
# ... continue for audio_in[15:10] and audio_out[15:8]

## Audio Valid/Ready Control Signals
set_property -dict {PACKAGE_PIN W14 IOSTANDARD LVCMOS33} [get_ports audio_valid]
set_property -dict {PACKAGE_PIN Y14 IOSTANDARD LVCMOS33} [get_ports audio_ready]

##==============================================================================
## Timing Constraints
##==============================================================================
## Input Delay Constraints (assuming external source synchronous to audio_clk)
set_input_delay -clock [get_clocks audio_clk] -max 5.000 [get_ports {audio_in[*]}]
set_input_delay -clock [get_clocks audio_clk] -min 1.000 [get_ports {audio_in[*]}]
set_input_delay -clock [get_clocks audio_clk] -max 5.000 [get_ports audio_valid]
set_input_delay -clock [get_clocks audio_clk] -min 1.000 [get_ports audio_valid]

## Output Delay Constraints
set_output_delay -clock [get_clocks audio_clk] -max 5.000 [get_ports {audio_out[*]}]
set_output_delay -clock [get_clocks audio_clk] -min -1.000 [get_ports {audio_out[*]}]
set_output_delay -clock [get_clocks audio_clk] -max 5.000 [get_ports audio_ready]
set_output_delay -clock [get_clocks audio_clk] -min -1.000 [get_ports audio_ready]

## Control Signal False Paths (asynchronous switches/buttons)
set_false_path -from [get_ports rst_n]
set_false_path -from [get_ports attack_boost]
set_false_path -from [get_ports sustain_boost]
set_false_path -from [get_ports bypass]

## LED Output False Paths (no timing requirements)
set_false_path -to [get_ports {led[*]}]

##==============================================================================
## Physical Constraints
##==============================================================================
## Set reasonable drive strength for outputs
set_property DRIVE 8 [get_ports {audio_out[*]}]
set_property DRIVE 8 [get_ports audio_ready]
set_property DRIVE 4 [get_ports {led[*]}]

## Input buffers
set_property PULLUP true [get_ports audio_valid]

##==============================================================================
## Configuration Settings
##==============================================================================
set_property BITSTREAM.GENERAL.COMPRESS TRUE [current_design]
set_property BITSTREAM.CONFIG.CONFIGRATE 50 [current_design]
set_property CONFIG_VOLTAGE 3.3 [current_design]
set_property CFGBVS VCCO [current_design]

##==============================================================================
## Notes for Custom Audio Interfaces
##==============================================================================
## If using I2S audio codec (e.g., SSM2603):
## - Uncomment and adapt the following pin assignments
## - You'll need an I2S controller module (not included in this design)
##
# ## I2S Interface (example for PMOD I2S2)
# set_property -dict {PACKAGE_PIN V12 IOSTANDARD LVCMOS33} [get_ports i2s_mclk]
# set_property -dict {PACKAGE_PIN W16 IOSTANDARD LVCMOS33} [get_ports i2s_lrclk]
# set_property -dict {PACKAGE_PIN J15 IOSTANDARD LVCMOS33} [get_ports i2s_sclk]
# set_property -dict {PACKAGE_PIN H15 IOSTANDARD LVCMOS33} [get_ports i2s_sdin]
# set_property -dict {PACKAGE_PIN V13 IOSTANDARD LVCMOS33} [get_ports i2s_sdout]

##==============================================================================
## End of Constraints File
##==============================================================================
