##########################################################################################
# FINAL CHECKS / OUTPUTS / REPORTS -- DUAL-CORE CORTEX-M0 CMSDK + SAED05
#
# PURPOSE
# -------
# This script performs the final verification and output-generation stage of
# the physical-design flow.
#
# It should be run after:
#
#   - Floorplanning
#   - Power planning
#   - Placement
#   - CTS
#   - Signal routing
#   - route_opt
#
# The script performs four main tasks:
#
#   1. Verify the final physical implementation.
#   2. Generate timing / QoR reports.
#   3. Export final netlist, DEF, SDC, SDF, and SPEF files.
#   4. Stream out the final GDSII layout.
#
#
# IMPORTANT
# ---------
#
# IR-drop analysis is intentionally NOT performed here.
#
# The course uses a separate IR-drop analysis script with:
#
#   - Explicit virtual supply pads
#   - A controlled supply voltage
#   - A fixed comparison power budget
#
# This avoids having two different IR-drop methodologies in the flow.
##########################################################################################


##########################################################################################
# OUTPUT DIRECTORY
##########################################################################################

set ICC_FILE_DUMPS ${RESULTS_DIR}


##########################################################################################
# CURRENT DESIGN / BASELINE SCENARIO
#
# Return to the nominal TT scenario before performing the general final checks.
#
# Scenario-specific timing/parasitic outputs are generated later by explicitly
# switching among:
#
#       func_tt
#       func_slow
#       func_fast
##########################################################################################

current_scenario func_tt

puts ""
puts "======================================================================"
puts " FINAL PHYSICAL-DESIGN CHECKS"
puts "======================================================================"

puts "Current block   : [get_object_name [current_block]]"
puts "Current scenario: [get_object_name [current_scenario]]"


##########################################################################################
# ROUTING-TRACK CONFIGURATION
#
# Record the final lower-metal track structure.
#
# This is particularly useful for SAED05 because MEI-ME5 contain the
# technology-specific track / coloring structure configured earlier in the
# flow.
##########################################################################################

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.tracks.rpt {

    foreach l {MEI ME1 ME2 ME3 ME4 ME5} {

        puts "============================================================"
        puts "TRACKS: $l"
        puts "============================================================"

        report_tracks \
            -layer $l \
            -significant_digits 4
    }
}


##########################################################################################
# CLOCK ROUTING RULES
#
# Record the routing-layer rules used by CTS.
##########################################################################################

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.clock_routing_rules.rpt {
    report_clock_routing_rules
}


##########################################################################################
# RECONNECT PG AFTER ROUTE_OPT
#
# route_opt may insert additional optimization cells.
#
# Reconnect their logical VDD / VSS pins before running the final PG checks.
##########################################################################################

connect_pg_net -net $NDM_POWER_NET \
    [get_pins -hierarchical "*/$NDM_POWER_PORT"]

connect_pg_net -net $NDM_GROUND_NET \
    [get_pins -hierarchical "*/$NDM_GROUND_PORT"]


##########################################################################################
# VERIFY SRAM MACROS
#
# The eight SRAM macros should still exist and remain placed/fixed at their
# floorplanned locations.
#
# Record their final physical status for debugging and project verification.
##########################################################################################

set SRAM_MACROS \
    [get_cells -hierarchical -filter "ref_name == $SRAM_MACRO_REF"]

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.sram_status.rpt {

    puts "SRAM macro count = [sizeof_collection $SRAM_MACROS]"

    foreach_in_collection m $SRAM_MACROS {

        puts "[get_object_name $m]  physical_status=[get_attribute $m physical_status]  is_fixed=[get_attribute $m is_fixed]  is_placed=[get_attribute $m is_placed]"
    }
}


##########################################################################################
# FINAL PLACEMENT LEGALITY
#
# Verify that all cells remain legally placed after CTS, routing, and route_opt.
##########################################################################################

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.legality.rpt {
    check_legality -verbose
}


##########################################################################################
# FINAL POWER-GRID DRC
#
# Check physical design-rule compliance of the final PG network.
##########################################################################################

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.pg_drc.rpt {
    check_pg_drc
}


##########################################################################################
# FINAL POWER-GRID CONNECTIVITY
#
# Verify logical / physical connectivity of VDD and VSS throughout the final
# implementation.
##########################################################################################

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.pg_connectivity.rpt {

    check_pg_connectivity \
        -nets [list $NDM_POWER_NET $NDM_GROUND_NET]
}


##########################################################################################
# FINAL ROUTABILITY SANITY CHECK
#
# At this stage routing has already been completed, so this is not used to
# predict whether placement can be routed.
#
# It is retained as a final physical-design diagnostic and can help identify
# extreme congestion / routing-resource problems.
##########################################################################################

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.routability.rpt {
    check_routability
}


##########################################################################################
# FINAL ROUTING / DRC CHECK
#
# This is the main final signal-routing verification.
#
# Students should inspect this report rather than assuming that successful
# completion of route_auto / route_opt means that the design is DRC-clean.
##########################################################################################

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.routes.rpt {
    check_routes
}


##########################################################################################
# PHYSICAL / LOGICAL DESIGN OUTPUTS
#
# These files describe the final implemented design and are not tied to one
# particular timing corner.
#
#
# Verilog:
#
#       Final gate-level logical netlist.
#
#
# DEF:
#
#       Final physical implementation information, including routed nets and
#       routing blockages.
##########################################################################################

write_verilog \
    ${ICC_FILE_DUMPS}/${DESIGN_NAME}.pnr.v

write_def \
    -all_routing_blockages \
    -routed_nets \
    ${ICC_FILE_DUMPS}/${DESIGN_NAME}.pnr.def


##########################################################################################
# TT-CORNER OUTPUTS
#
# func_tt represents the nominal process / voltage / temperature scenario.
#
# Generate:
#
#       SDC   Timing constraints
#       SDF   Annotated delays
#       SPEF  Extracted parasitics
#
# Also generate both setup-style (max-delay) and hold-style (min-delay)
# timing reports.
##########################################################################################

current_scenario func_tt


write_sdc \
    -output ${ICC_FILE_DUMPS}/${DESIGN_NAME}.pnr.tt.sdc


write_sdf \
    ${ICC_FILE_DUMPS}/${DESIGN_NAME}.pnr.tt.sdf


write_parasitics \
    -format SPEF \
    -output ${ICC_FILE_DUMPS}/${DESIGN_NAME}.pnr.tt.spef


##########################################################################################
# TT MAX-DELAY / SETUP TIMING
##########################################################################################

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.tt.max.tim {

    report_timing \
        -capacitance \
        -transition_time \
        -input_pins \
        -nets \
        -delay max \
        -nosplit
}


##########################################################################################
# TT MIN-DELAY / HOLD TIMING
##########################################################################################

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.tt.min.tim {

    report_timing \
        -capacitance \
        -transition_time \
        -input_pins \
        -nets \
        -delay min \
        -nosplit
}


##########################################################################################
# SLOW-CORNER OUTPUTS
#
# The slow corner is generally the most important scenario for setup timing.
#
# Generate:
#
#       SDF
#       SPEF
#       Maximum-delay timing report
##########################################################################################

current_scenario func_slow


write_sdf \
    ${ICC_FILE_DUMPS}/${DESIGN_NAME}.pnr.slow.sdf


write_parasitics \
    -format SPEF \
    -output ${ICC_FILE_DUMPS}/${DESIGN_NAME}.pnr.slow.spef


redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.slow.max.tim {

    report_timing \
        -capacitance \
        -transition_time \
        -input_pins \
        -nets \
        -delay max \
        -nosplit
}


##########################################################################################
# FAST-CORNER OUTPUTS
#
# The fast corner is generally the most important scenario for hold timing.
#
# Generate:
#
#       SDF
#       SPEF
#       Minimum-delay timing report
##########################################################################################

current_scenario func_fast


write_sdf \
    ${ICC_FILE_DUMPS}/${DESIGN_NAME}.pnr.fast.sdf


write_parasitics \
    -format SPEF \
    -output ${ICC_FILE_DUMPS}/${DESIGN_NAME}.pnr.fast.spef


redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.fast.min.tim {

    report_timing \
        -capacitance \
        -transition_time \
        -input_pins \
        -nets \
        -delay min \
        -nosplit
}


##########################################################################################
# GENERAL REPORTS
#
# Return to the nominal TT scenario before generating the general project
# reports.
##########################################################################################

current_scenario func_tt


##########################################################################################
# PLACEMENT UTILIZATION
#
# Report how much of the available core area is occupied by the implemented
# cell population.
#
# This is particularly useful when comparing alternative floorplans.
##########################################################################################

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.placement_utilization.rpt {
    report_utilization -verbose
}


##########################################################################################
# FINAL QUALITY OF RESULTS
#
# This replaces the separate report_qor invocation from the old post-route
# checking script.
##########################################################################################

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.qor.rpt {
    report_qor
}


##########################################################################################
# FINAL CONSTRAINT STATUS
##########################################################################################

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.constraints.rpt {
    report_constraints
}


##########################################################################################
# FINAL CLOCK SKEW
#
# Record the clock-tree skew after routing and final optimization.
#
# This is preferable to relying only on the report generated immediately
# after CTS because subsequent routing / optimization can alter the final
# physical timing environment.
##########################################################################################

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.clock_skew_final.rpt {
    report_clock_timing -type skew
}

##########################################################################################
# FINAL POWER
#
##########################################################################################

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.power.rpt {
    report_power -nosplit -hier
}

# Misma potencia con 4 cifras, para calcular la energía por ciclo
redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.power_detail.rpt {
    report_power -nosplit -hier -significant_digits 4
}

# Potencia por grupo, con el árbol de reloj aparte
redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.power_groups.rpt {
    report_power -nosplit -significant_digits 4
}


##########################################################################################
# GDSII STREAM-OUT
#
# GDSII is the final geometric representation of the layout.
#
# The standard-cell and SRAM GDS files are merged with the routed top-level
# design so that the resulting file contains the complete physical hierarchy.
##########################################################################################

set GDS_FILE \
    "${ICC_FILE_DUMPS}/${DESIGN_NAME}.pnr.gds"

set GDS_SOURCE_REPORT \
    "${REPORTS_DIR}/${DESIGN_NAME}.gds_sources.rpt"

set GDS_MERGE_FILES [list \
    $RVT_GDS \
    $HVT_GDS \
    $SHT_GDS \
    $MEMIP_GDS \
]


write_gds \
    -design $DESIGN_NAME \
    -layer_map $GDS_MAP_FILE \
    -merge_files $GDS_MERGE_FILES \
    -output_pin all \
    -report_cell_source $GDS_SOURCE_REPORT \
    -long_names \
    $GDS_FILE


##########################################################################################
# FINAL SUMMARY
##########################################################################################

puts ""
puts "======================================================================"
puts " FINAL PHYSICAL-DESIGN OUTPUTS COMPLETE"
puts "======================================================================"
puts "Design             : $DESIGN_NAME"
puts "Final scenario     : [get_object_name [current_scenario]]"
puts "SRAM macros        : [sizeof_collection $SRAM_MACROS]"
puts "Results directory  : $ICC_FILE_DUMPS"
puts "Reports directory  : $REPORTS_DIR"
puts "GDSII              : $GDS_FILE"
puts "======================================================================"
puts ""
