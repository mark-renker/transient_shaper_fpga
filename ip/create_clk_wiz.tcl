##==============================================================================
## Clocking Wizard IP Creation Script
##==============================================================================
## Description: Creates Clocking Wizard IP for audio clock generation
##              Converts 125 MHz system clock to 24.576 MHz audio clock
##              (Supports 48kHz sample rate with 512x oversampling)
##
## Usage: source create_clk_wiz.tcl
##==============================================================================

# Create project IP directory if it doesn't exist
file mkdir [get_property DIRECTORY [current_project]]/[current_project].srcs/sources_1/ip

# Create Clocking Wizard IP
create_ip -name clk_wiz -vendor xilinx.com -library ip -version 6.0 \
          -module_name audio_clk_wiz \
          -dir [get_property DIRECTORY [current_project]]/[current_project].srcs/sources_1/ip

# Configure Clocking Wizard
set_property -dict [list \
    CONFIG.PRIMITIVE {MMCM} \
    CONFIG.PRIM_SOURCE {Global_buffer} \
    CONFIG.PRIM_IN_FREQ {125.000} \
    CONFIG.CLKOUT1_USED {true} \
    CONFIG.CLKOUT1_REQUESTED_OUT_FREQ {24.576} \
    CONFIG.CLKOUT2_USED {false} \
    CONFIG.RESET_TYPE {ACTIVE_LOW} \
    CONFIG.RESET_PORT {resetn} \
    CONFIG.CLKIN1_JITTER_PS {80.0} \
    CONFIG.CLKOUT1_DRIVES {BUFG} \
    CONFIG.CLKOUT1_REQUESTED_PHASE {0.000} \
    CONFIG.CLKOUT1_REQUESTED_DUTY_CYCLE {50.000} \
    CONFIG.FEEDBACK_SOURCE {FDBK_AUTO} \
    CONFIG.USE_LOCKED {true} \
    CONFIG.USE_RESET {true} \
] [get_ips audio_clk_wiz]

# Generate IP
generate_target all [get_files audio_clk_wiz.xci]

puts "INFO: Clocking Wizard IP created successfully"
puts "INFO: Input clock: 125 MHz"
puts "INFO: Output clock: 24.576 MHz (audio clock)"
puts "INFO: Use 'locked' output to ensure clock stability before enabling design"

##==============================================================================
## Alternative Configuration: Dual Clock Output
##==============================================================================
## Uncomment below to generate both 24.576 MHz (audio) and 100 MHz (AXI)
##
# set_property -dict [list \
#     CONFIG.CLKOUT2_USED {true} \
#     CONFIG.CLKOUT2_REQUESTED_OUT_FREQ {100.000} \
# ] [get_ips audio_clk_wiz]
##==============================================================================
