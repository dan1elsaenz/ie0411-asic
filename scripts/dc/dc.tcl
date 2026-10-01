##########################################################################################
# DESIGN COMPILER FLOW — DUAL-CORE CORTEX-M0 CMSDK + SAED05
#
# PURPOSE
# -------
# This is the MAIN Design Compiler (DC) synthesis script for the project.
#
# It takes the RTL description of the dual-core Cortex-M0 CMSDK system and
# transforms it into a gate-level implementation using the SAED05 standard-cell
# and memory libraries.
#
# Main stages:
#
#   1. Configure the project workspace
#   2. Load SAED05 technology and library information
#   3. Define RTL source locations
#   4. Analyze and elaborate the RTL
#   5. Verify that the expected hard SRAM macros are present
#   6. Apply timing constraints
#   7. Run logic synthesis and optimization
#   8. Generate the synthesized netlist, constraints, and reports
#
# The outputs generated here are later used as the starting point for the ICC2
# physical-design flow.
#
# STUDENTS:
#
# The ORDER of the synthesis flow is part of the provided baseline.
#
# >>> DO NOT REORDER OR REMOVE FLOW STEPS <<<
#
# Most experiments should be performed by changing parameters in
# project_config.tcl or in files explicitly identified by the project
# instructions.
##########################################################################################


##########################################################################################
# PROJECT WORKING DIRECTORY
#
# WORK_DIR is the root directory of the project.
#
# All scripts, synthesis results, synthesis reports, and ICC2 outputs are
# organized relative to this directory.
#
# The directory is created if it does not already exist.
#
# STUDENTS:
#   This path corresponds to your course project workspace.
##########################################################################################

set WORK_DIR [file normalize "~/ie0411/proyecto/WORK"]

if {[catch {file mkdir $WORK_DIR} errorMsg]} {
    puts "Failed to create directory structure: $errorMsg"
} else {
    puts "Directory structure successfully validated/created."
}

cd $WORK_DIR


##########################################################################################
# SCRIPT DIRECTORIES
#
# DC_SCRIPT_DIR
#   Contains Design Compiler-specific scripts such as:
#     - rtl.list
#     - constraints.sdc
#
# SCRIPTS_DIR
#   Contains common project configuration files.
#
# common_setup.tcl loads:
#
#   - project_config.tcl
#   - SAED05 timing libraries
#   - technology files
#   - library search paths
#   - shared technology constants
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

set DC_SCRIPT_DIR "${WORK_DIR}/scripts/dc"
set SCRIPTS_DIR   "${WORK_DIR}/scripts"

source "${SCRIPTS_DIR}/common_setup.tcl"


##########################################################################################
# RUN-SPECIFIC OUTPUT DIRECTORIES
#
# Each Design Compiler execution receives a timestamp-based run name.
#
# Example:
#
#       my_run_2026_09_02__08_30
#
# A new report directory and result directory are created for every run.
#
# This prevents previous experiments from being overwritten and makes it
# possible to compare different synthesis attempts.
#
# STUDENTS:
#   Leave this mechanism unchanged.
##########################################################################################

set timestamp [clock format [clock seconds] -format "%Y_%m_%d__%H_%M"]
set tag_name "my_run_$timestamp"

set REPORTS_DIR "${WORK_DIR}/${tag_name}__DC_reports"
set RESULTS_DIR "${WORK_DIR}/${tag_name}__DC_results"

file mkdir $RESULTS_DIR $REPORTS_DIR


##########################################################################################
# STANDARD REPORT FILE NAMES
#
# These variables define the names used for some of the most important
# synthesis reports.
#
# The reports themselves are generated near the end of this script.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

set DCRM_FINAL_AREA_REPORT  ${DESIGN_NAME}.area.rpt
set DCRM_FINAL_POWER_REPORT ${DESIGN_NAME}.power.rpt
set DCRM_FINAL_QOR_REPORT   ${DESIGN_NAME}.qor.rpt


##########################################################################################
# SAED05 LIBRARIES
#
# Design Compiler must know which standard-cell and memory timing libraries it
# may use during synthesis.
#
# The required variables are defined in common_setup.tcl.
#
# search_path
#   Adds the SAED05 library directories to the locations searched by DC.
#
# target_library
#   Defines the cells that DC may use when mapping the RTL into gates.
#
# link_library
#   Defines the libraries used to resolve instantiated cells and macros.
#
# ACTIVE_CORNER, defined in common_setup.tcl / project configuration, selects
# which PVT corner is used for this synthesis run.
#
# STUDENTS:
#   Keep the provided library setup unchanged unless the project explicitly
#   asks you to synthesize at a different PVT corner.
##########################################################################################

set search_path [concat $search_path $ADDITIONAL_SEARCH_PATH]

set target_library ${TARGET_LIBRARY_FILES}
set link_library   ${LINK_LIBRARY_FILES}


##########################################################################################
# DESIGN COMPILER APPLICATION OPTIONS
#
# These options configure how Design Compiler interprets the RTL, performs
# optimization, and writes the synthesized design.
#
# They are part of the validated baseline flow.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

set_app_var verilogout_no_tri true
set_app_var timing_enable_multiple_clocks_per_reg true
set_app_var enable_recovery_removal_arcs true
set_app_var verilogout_show_unconnected_pins true
set_app_var compile_seqmap_propagate_constants false
set_app_var sh_enable_page_mode false
set_app_var report_default_significant_digits 4
set_app_var hdlin_vrlg_std 2001


##########################################################################################
# RTL SEARCH PATHS / FILE LIST
#
# The complete design is distributed across several CMSDK and Cortex-M0 RTL
# directories.
#
# These paths contain modules for components such as:
#
#   - Cortex-M0 processor cores
#   - AHB infrastructure
#   - APB infrastructure
#   - GPIO
#   - UART
#   - Timers
#   - Watchdog
#   - Memory interfaces
#   - Technology-specific modules
#
# rtl.list contains the actual ordered list of Verilog files that must be
# analyzed.
#
# IMPORTANT:
#
# The directory list below helps DC locate referenced RTL modules, but the
# compilation order is defined by rtl.list.
#
# >>> STUDENTS: DO NOT MODIFY THESE PATHS OR THE SOURCE COMMAND <<<
##########################################################################################

set rtl_search_path [list \
    ${CMSDK_ROOT}/systems/cortex_m0_mcu/verilog \
    ${CMSDK_ROOT}/logical/models/memories \
    ${CMSDK_ROOT}/logical/cmsdk_ahb_gpio/verilog \
    ${CMSDK_ROOT}/logical/cmsdk_apb_timer/verilog \
    ${CMSDK_ROOT}/logical/cmsdk_apb_dualtimers/verilog \
    ${CMSDK_ROOT}/logical/cmsdk_apb_watchdog/verilog \
    ${CMSDK_ROOT}/logical/cmsdk_apb_uart/verilog \
    ${CMSDK_ROOT}/logical/cmsdk_ahb_default_slave/verilog \
    ${CMSDK_ROOT}/logical/cmsdk_ahb_slave_mux/verilog \
    ${CMSDK_ROOT}/logical/cmsdk_ahb_to_apb/verilog \
    ${CMSDK_ROOT}/logical/cmsdk_ahb_to_sram/verilog \
    ${CMSDK_ROOT}/logical/cmsdk_apb_slave_mux/verilog \
    ${CMSDK_ROOT}/logical/cmsdk_apb_subsystem/verilog \
    ${CMSDK_ROOT}/logical/cmsdk_ahb_bitband/verilog \
    ${CMSDK_ROOT}/logical/cmsdk_ahb_master_mux/verilog \
    ${CMSDK_ROOT}/logical/cmsdk_iop_gpio/verilog \
    ${CORTEXM0_ROOT}/logical/models/cells \
    ${CORTEXM0_ROOT}/logical/cortexm0_integration/verilog \
    ${CORTEXM0_ROOT}/logical/cortexm0/verilog \
    ${CORTEXM0_ROOT}/logical/cortexm0_dap/verilog \
    ${TECH_RTL_ROOT} \
]

set search_path [concat $search_path $rtl_search_path]

source ${DC_SCRIPT_DIR}/rtl.list


##########################################################################################
# RTL ANALYSIS AND ELABORATION
#
# This stage converts the RTL source files into Design Compiler's internal
# representation of the hardware.
#
# analyze
#   Parses and compiles the Verilog source files.
#
# elaborate
#   Builds the hierarchy of the selected top-level module and resolves
#   parameters and RTL structure.
#
# current_design
#   Selects the top-level design on which subsequent commands operate.
#
# link
#   Resolves instantiated modules, standard cells, and memory macros against
#   the available libraries.
#
# uniquify
#   Creates unique design instances where needed so hierarchy-specific
#   optimizations can be performed safely.
#
# check_design
#   Performs structural checks and writes the results to a report.
#
# >>> STUDENTS: DO NOT MODIFY THE SEQUENCE <<<
##########################################################################################

analyze -format verilog $RTL_LIST

elaborate -library WORK -update $DESIGN_NAME
current_design $DESIGN_NAME

link

uniquify -dont_skip_empty_designs
current_design $DESIGN_NAME

check_design > ${REPORTS_DIR}/${DESIGN_NAME}.check_design.rpt


##########################################################################################
# HARD SRAM MACROS
#
# The shared 4 KiB data memory in this design is implemented using hard SRAM
# macros from the SAED05 MEMIP library.
#
# Expected memory organization:
#
#       8 instances of MEMIP1RW512x8
#
# Hard macros differ from synthesized standard-cell logic:
#
#   - Their internal implementation is already fixed.
#   - Design Compiler must NOT optimize or replace their internal structure.
#   - ICC2 will later place each macro as a physical block.
#
# The script therefore:
#
#   1. Finds all instantiated SRAM macros.
#   2. Verifies that the expected number exists.
#   3. Applies dont_touch so they remain intact during synthesis.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

# The 4 KiB shared data SRAM must remain as 8 hard MEMIP macros.

set sram_cells \
    [get_cells -hierarchical -filter "ref_name == $SRAM_MACRO_REF"]

set sram_count [sizeof_collection $sram_cells]

puts "INFO: Found $sram_count instances of $SRAM_MACRO_REF"

if {$sram_count != $SRAM_MACRO_COUNT} {
    error "Expected $SRAM_MACRO_COUNT SRAM macros, found $sram_count"
}

set_dont_touch $sram_cells


##########################################################################################
# SAED05 LIBRARY SANITY CHECK
#
# Print important information about the selected technology configuration.
#
# The log should show:
#
#   - Active synthesis corner
#   - SRAM macro reference
#   - Number of SRAM instances
#
# get_lib_cells is also used to verify that the SRAM macro exists in the
# loaded libraries.
#
# STUDENTS:
#   Check this information when diagnosing a synthesis setup problem.
##########################################################################################

puts "============================================================"
puts "SAED05 library sanity check"
puts "============================================================"
puts "INFO: Active corner = $ACTIVE_CORNER"
puts "INFO: SRAM macro    = $SRAM_MACRO_REF"
puts "INFO: SRAM count    = $sram_count"

get_lib_cells -quiet */$SRAM_MACRO_REF

puts "============================================================"


##########################################################################################
# GENERAL SYNTHESIS PREPARATION
#
# auto_wire_load_selection
#   Allows DC to select an appropriate wire-load model when applicable.
#
# set_verification_priority
#   Gives high priority to preserving design equivalence during optimization.
#
# set_fix_multiple_port_nets
#   Prevents problematic multi-port nets by inserting buffers where required.
#
# These are part of the baseline synthesis setup.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

set auto_wire_load_selection true
set_verification_priority -all -high
set_fix_multiple_port_nets \
    -buffer_constants \
    -feedthroughs \
    -outputs \
    -constants


##########################################################################################
# CLOCK GATING
#
# Clock gating can reduce dynamic power by disabling the clock to inactive
# sequential logic.
#
# However, automatic SAED05 clock-gating insertion is NOT configured in this
# baseline flow.
#
# If USE_CLOCK_GATING is set to true, the script intentionally stops instead
# of attempting an unsupported configuration.
#
# >>> STUDENTS: LEAVE USE_CLOCK_GATING DISABLED <<<
##########################################################################################

if {$USE_CLOCK_GATING == "true"} {
    error "SAED05 clock-gating insertion has not yet been configured."
}


##########################################################################################
# TIMING CONSTRAINTS
#
# constraints.sdc defines the timing environment seen by Design Compiler.
#
# It includes constraints such as:
#
#   - Clock definitions
#   - Clock periods
#   - Clock uncertainty
#   - Input transitions
#   - Output loading
#   - Input/output timing relationships
#
# These constraints guide synthesis optimization.
#
# IMPORTANT:
#
# A more aggressive timing target usually causes Design Compiler to work
# harder to reduce delay, which may affect:
#
#   - Cell selection
#   - Area
#   - Power
#
# Timing-target parameters are primarily defined in project_config.tcl.
#
# STUDENTS:
#   Do not change this source command or its position in the flow.
##########################################################################################

source -echo -verbose ${DC_SCRIPT_DIR}/constraints.sdc


##########################################################################################
# SAED05 MAX-CAPACITANCE WORKAROUND
#
# The SAED05 standard-cell CCS Liberty files contain extremely small
# max_capacitance limits (for example, values around 1.1e-05 pF).
#
# These values are inconsistent with the characterized cell input
# capacitances and timing-table load ranges and are not useful for this
# educational synthesis flow.
#
# Therefore, the max_capacitance attribute is removed from STANDARD-CELL
# library pins for this Design Compiler session.
#
# IMPORTANT:
#
# This applies only to the RVT, HVT, and SHT standard-cell libraries.
#
# The MEMIP SRAM constraints are left unchanged.
#
# This workaround is part of the validated baseline.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

set SAED05_STD_LIBS [list \
    saed05rvt_base_ccs_tt0p75v25c \
    saed05hvt_base_ccs_tt0p75v25c \
    saed05sht_base_ccs_tt0p75v25c \
]

foreach lib $SAED05_STD_LIBS {

    set libpins [get_lib_pins -quiet "${lib}/*/*"]

    if {[sizeof_collection $libpins] == 0} {
        error "No library pins found for $lib"
    }

    set removed_pins [remove_attribute -quiet $libpins max_capacitance]

    puts "INFO: Removed max_capacitance from [sizeof_collection $removed_pins] pins in $lib"
}


##########################################################################################
# SYNTHESIS
#
# compile_ultra performs the main RTL-to-gates optimization and technology
# mapping step.
#
# During this stage Design Compiler transforms the elaborated RTL into a
# gate-level implementation using cells from the SAED05 libraries while
# attempting to satisfy the timing and design constraints.
#
# Because clock-gating insertion is disabled in the baseline, the normal path
# is:
#
#       compile_ultra -exact_map -no_autoungroup
#
# -exact_map
#   Requests exact technology mapping behavior for the available library.
#
# -no_autoungroup
#   Preserves the design hierarchy rather than automatically flattening it.
#
# The alternative clock-gating branch remains in the script for compatibility
# with the project configuration, but the earlier check prevents it from being
# used until SAED05 clock-gating insertion has been configured.
#
# >>> STUDENTS: DO NOT MODIFY THE SYNTHESIS COMMANDS <<<
##########################################################################################

if {$USE_CLOCK_GATING == "true"} {
    compile_ultra -gate_clock -no_autoungroup
} else {
    compile_ultra -exact_map -no_autoungroup
}


##########################################################################################
# OUTPUTS AND REPORTS
#
# After synthesis, the script writes both machine-readable design outputs and
# human-readable reports.
#
# IMPORTANT OUTPUT FILES
# ----------------------
#
# .ddc
#   Synopsys internal representation of the synthesized design.
#
# .v
#   Synthesized gate-level Verilog netlist.
#
# .sdc
#   Timing constraints exported for the physical-design flow.
#
# The .v and .sdc files become direct inputs to ICC2.
#
#
# IMPORTANT REPORTS
# -----------------
#
# QoR report
#   General synthesis Quality-of-Results summary.
#
# Threshold-voltage report
#   Shows usage of RVT/HVT/SHT cell groups.
#
# Timing report
#   Reports important timing paths and electrical information.
#
# Area report
#   Reports implementation area.
#
# Power report
#   Provides synthesis-stage power estimates.
#
# Reference/resources reports
#   Show cell usage and hierarchical resource information.
#
# Constraint reports
#   Identify remaining design/timing violations.
#
# Clock-gating report
#   Reports clock-gating information.
#
# STUDENTS:
#
# These reports are important for analyzing and comparing your experiments.
# Do not modify the report-generation commands unless explicitly instructed.
##########################################################################################

change_names -hierarchy -rules verilog -log_changes ${REPORTS_DIR}/${DESIGN_NAME}.change_names.log

write -format ddc -hierarchy -output ${RESULTS_DIR}/${DESIGN_NAME}.ddc
write -format verilog -hierarchy -output ${RESULTS_DIR}/${DESIGN_NAME}.v
write_sdc -version 2.1 -full_path_lib_names ${RESULTS_DIR}/${DESIGN_NAME}.sdc

report_qor > ${REPORTS_DIR}/${DCRM_FINAL_QOR_REPORT}

report_threshold_voltage_group \
    > ${REPORTS_DIR}/${DESIGN_NAME}.threshold_volt_group.rpt

report_timing -input_pins -capacitance -transition_time -nets -significant_digits 4 \
    -nosplit -nworst 10 -max_paths 500 \
    > ${REPORTS_DIR}/${DESIGN_NAME}.timing.rpt

report_area -hierarchy -nosplit \
    > ${REPORTS_DIR}/${DCRM_FINAL_AREA_REPORT}

report_power -nosplit -hier \
    > ${REPORTS_DIR}/${DCRM_FINAL_POWER_REPORT}

report_reference -nosplit -hierarchy \
    > ${REPORTS_DIR}/${DESIGN_NAME}.reference.rpt

report_resources -nosplit -hierarchy \
    > ${REPORTS_DIR}/${DESIGN_NAME}.resources.rpt

check_timing \
    > ${REPORTS_DIR}/${DESIGN_NAME}.check_timing.rpt

report_constraint -nosplit -all_violators \
    > ${REPORTS_DIR}/${DESIGN_NAME}.allvio.rpt

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.max_cap.rpt {
    report_constraint -max_capacitance -all_violators -nosplit
}

report_timing -capacitance -transition_time -input_pins -nosplit \
    > ${REPORTS_DIR}/${DESIGN_NAME}.worst_setup_path.rpt

report_clock_gating \
    > ${REPORTS_DIR}/${DESIGN_NAME}.clock_gating.rpt


##########################################################################################
# UPDATE SYMBOLIC LINKS TO THE MOST RECENT DESIGN COMPILER RUN
#
# Each synthesis run has its own timestamped results and reports directories.
#
# The symbolic links:
#
#       last_DC_results
#       last_DC_reports
#
# always point to the most recently completed DC run.
#
# This gives the ICC2 script a stable path from which to obtain the latest:
#
#       gate-level Verilog
#       SDC constraints
#
# without needing to know the timestamp of the synthesis run.
#
# Safety check:
#
# If either destination already exists but is NOT a symbolic link, the script
# stops rather than deleting a real directory.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

foreach {link_name target_dir} [list \
    "${WORK_DIR}/last_DC_results" $RESULTS_DIR \
    "${WORK_DIR}/last_DC_reports" $REPORTS_DIR \
] {

    if {![catch {file lstat $link_name link_info}]} {
        if {$link_info(type) eq "link"} {
            file delete -force $link_name
        } else {
            error "$link_name exists but is not a symbolic link"
        }
    }

    file link -symbolic $link_name [file normalize $target_dir]

    puts "INFO: $link_name -> [file normalize $target_dir]"
}
