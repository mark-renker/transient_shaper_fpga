##==============================================================================
## Vivado Project Creation Script
## Transient Shaper for Zybo Z7-20
##==============================================================================
## Description: Automated project setup for transient shaper design
## Usage: vivado -mode batch -source create_project.tcl
##        or from Vivado TCL console: source create_project.tcl
##==============================================================================

set project_name "transient_shaper_zybo"
set project_dir [file dirname [info script]]
set part_number "xc7z020clg400-1"
set board_part "digilentinc.com:zybo-z7-20:part0:1.0"

puts "========================================"
puts "Creating Vivado Project"
puts "========================================"
puts "Project: $project_name"
puts "Part: $part_number"
puts "Directory: $project_dir"
puts ""

##==============================================================================
## Create Project
##==============================================================================
if {[file exists "$project_dir/$project_name.xpr"]} {
    puts "WARNING: Project already exists. Opening existing project..."
    open_project "$project_dir/$project_name.xpr"
} else {
    create_project $project_name $project_dir -part $part_number -force

    # Set board part if available
    if {[catch {set_property board_part $board_part [current_project]}]} {
        puts "WARNING: Board part not found. Using part only."
        puts "         Install Digilent board files for better support."
    } else {
        puts "Board part set: $board_part"
    }
}

##==============================================================================
## Add RTL Source Files
##==============================================================================
puts "\nAdding RTL source files..."

set rtl_files [list \
    "$project_dir/rtl/transient_shaper_core.v" \
    "$project_dir/rtl/transient_shaper_top.v" \
]

foreach file $rtl_files {
    if {[file exists $file]} {
        add_files -fileset sources_1 $file
        puts "  Added: $file"
    } else {
        puts "  WARNING: File not found: $file"
    }
}

# Optionally add AXI-Stream wrapper (commented out by default)
# add_files -fileset sources_1 "$project_dir/rtl/transient_shaper_axis.v"

##==============================================================================
## Add Constraints
##==============================================================================
puts "\nAdding constraints..."

set xdc_file "$project_dir/constraints/zybo_z7_transient_shaper.xdc"
if {[file exists $xdc_file]} {
    add_files -fileset constrs_1 $xdc_file
    puts "  Added: $xdc_file"
} else {
    puts "  WARNING: Constraints file not found: $xdc_file"
}

##==============================================================================
## Add Simulation Files
##==============================================================================
puts "\nAdding simulation files..."

set sim_files [list \
    "$project_dir/tb/tb_transient_shaper.v" \
]

foreach file $sim_files {
    if {[file exists $file]} {
        add_files -fileset sim_1 $file
        puts "  Added: $file"
    } else {
        puts "  WARNING: File not found: $file"
    }
}

##==============================================================================
## Set Top Module
##==============================================================================
set_property top transient_shaper_top [current_fileset]
set_property top tb_transient_shaper [get_filesets sim_1]

puts "\nTop module set: transient_shaper_top"
puts "Simulation top: tb_transient_shaper"

##==============================================================================
## Create Clocking Wizard IP
##==============================================================================
puts "\nCreating Clocking Wizard IP..."

if {[catch {
    # Check if IP already exists
    if {[llength [get_ips audio_clk_wiz]] > 0} {
        puts "  INFO: Clocking Wizard IP already exists"
    } else {
        source "$project_dir/ip/create_clk_wiz.tcl"
    }
} err]} {
    puts "  WARNING: Could not create Clocking Wizard IP"
    puts "  Error: $err"
    puts "  You can create it manually later using:"
    puts "  source ip/create_clk_wiz.tcl"
}

##==============================================================================
## Set Project Properties
##==============================================================================
puts "\nConfiguring project properties..."

# Set target language
set_property target_language Verilog [current_project]

# Set simulation properties
set_property -name {xsim.simulate.runtime} -value {100us} -objects [get_filesets sim_1]
set_property -name {xsim.simulate.log_all_signals} -value {true} -objects [get_filesets sim_1]

# Set synthesis properties
set_property strategy {Vivado Synthesis Defaults} [get_runs synth_1]
set_property {STEPS.SYNTH_DESIGN.ARGS.MORE OPTIONS} {-mode out_of_context} [get_runs synth_1]

# Set implementation properties
set_property strategy {Vivado Implementation Defaults} [get_runs impl_1]

puts "  Target language: Verilog"
puts "  Synthesis strategy: Vivado Synthesis Defaults"
puts "  Implementation strategy: Vivado Implementation Defaults"

##==============================================================================
## Update Compile Order
##==============================================================================
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

##==============================================================================
## Summary
##==============================================================================
puts ""
puts "========================================"
puts "Project Creation Complete!"
puts "========================================"
puts ""
puts "Project file: $project_dir/$project_name.xpr"
puts ""
puts "Next steps:"
puts "  1. Review design files in Project Manager"
puts "  2. Run simulation: launch_simulation"
puts "  3. Run synthesis: launch_runs synth_1"
puts "  4. Run implementation: launch_runs impl_1"
puts "  5. Generate bitstream: launch_runs impl_1 -to_step write_bitstream"
puts ""
puts "Quick commands:"
puts "  Simulation:   launch_simulation"
puts "  Synthesis:    launch_runs synth_1 -jobs 4"
puts "  Implement:    launch_runs impl_1 -jobs 4"
puts "  Bitstream:    launch_runs impl_1 -to_step write_bitstream"
puts ""

##==============================================================================
## Optional: Launch GUI (if in batch mode, this won't work)
##==============================================================================
if {[info exists rdi::mode] && $rdi::mode != "batch"} {
    puts "Opening Project GUI..."
    start_gui
}

puts "Script complete!"
