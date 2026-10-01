##########################################################################################
# CTS — DUAL-CORE CORTEX-M0 CMSDK + SAED05
#
# PURPOSE
# -------
# This script performs CLOCK TREE SYNTHESIS (CTS) and post-CTS optimization
# for the placed dual-core Cortex-M0 design.
#
# CTS is the stage where ICC2 builds the physical clock-distribution network.
#
# Before CTS, the clock is represented mainly as a logical timing constraint.
#
# After CTS, the design contains a physical clock tree composed of:
#
#   - Clock buffers / inverters
#   - Clock routing
#   - Branch points
#   - Physical delays between the clock source and sequential elements
#
# The main objectives are to:
#
#   - Deliver the clock to all sequential elements
#   - Control clock skew
#   - Control clock insertion delay
#   - Preserve timing
#   - Maintain placement and PG legality
#
#
# EXPECTED ENTRY STATE
# --------------------
#
# Before this script is executed:
#
#   - Floorplanning is complete.
#   - SRAM macros are placed and fixed.
#   - Power planning is complete.
#   - Boundary and TAP cells exist.
#   - Final standard-cell placement has been completed.
#   - The SAED05 preroute-aware placement/legalization rules are active.
#
#
# STUDENTS
# --------
#
# Most of this script is validated CTS flow infrastructure.
#
# The main design-space parameter exposed by the project is the CLOCK ROUTING
# LAYER RANGE:
#
#       CTS_MIN_ROUTING_LAYER
#       CTS_MAX_ROUTING_LAYER
#
# These variables are defined in project_config.tcl.
#
# Choosing higher routing layers for the clock can potentially provide:
#
#   + Lower wire resistance
#   + Better long-distance routing
#   + Reduced interaction with dense local signal routing
#
# but may also:
#
#   - Consume valuable upper-layer routing resources
#   - Interact with the power-distribution network
#
# Keep the baseline values unless the project explicitly asks you to explore
# clock-routing alternatives.
##########################################################################################


##########################################################################################
# CLOCK ROUTING
#
# CTS uses its own allowed routing-layer range for clock nets.
#
# Before assigning that range, verify that both project-level CTS variables
# exist.
#
# These checks make configuration errors fail immediately instead of allowing
# clock_opt to run with an unintended routing setup.
##########################################################################################

if {![info exists CTS_MIN_ROUTING_LAYER]} {
    error "CTS_MIN_ROUTING_LAYER is not defined"
}

if {![info exists CTS_MAX_ROUTING_LAYER]} {
    error "CTS_MAX_ROUTING_LAYER is not defined"
}


##########################################################################################
# RESTORE GENERAL SIGNAL ROUTING RANGE
#
# remove_ignored_layers -all
#
# clears any previous ignored-layer configuration that may remain from an
# earlier ICC2 stage or checkpoint.
#
# The normal project routing range is then re-established using:
#
#       MIN_ROUTING_LAYER
#       MAX_ROUTING_LAYER
#
# This represents the allowed routing range for the overall design.
#
# The CLOCK-SPECIFIC range is assigned separately below.
##########################################################################################

remove_ignored_layers -all

set_ignored_layers \
    -min_routing_layer $MIN_ROUTING_LAYER \
    -max_routing_layer $MAX_ROUTING_LAYER

puts "MIN_ROUTING_LAYER = $MIN_ROUTING_LAYER"
puts "MAX_ROUTING_LAYER = $MAX_ROUTING_LAYER"


##########################################################################################
# PRE-CTS ROUTABILITY CHECK
#
# Before building the clock tree, ask ICC2 to evaluate whether the current
# physical design appears routable.
#
# At this point the design already contains:
#
#   - Standard-cell placement
#   - Fixed SRAM macros
#   - PG preroutes
#   - TAP cells
#   - Boundary cells
#
# check_routability therefore provides a useful warning if the existing
# geometry leaves insufficient routing resources.
#
# STUDENTS:
#
# This is a diagnostic check. Review its output before interpreting any later
# CTS problems purely as clock-tree issues.
##########################################################################################

check_routability


##########################################################################################
# CLOCK-SPECIFIC ROUTING RULE
#
# Tell ICC2 which routing layers may be used for the CLOCK NETWORK.
#
#       CTS_MIN_ROUTING_LAYER
#           Lowest layer permitted for clock routing.
#
#       CTS_MAX_ROUTING_LAYER
#           Highest layer permitted for clock routing.
#
# -default_rule applies this routing rule to the default clock-routing
# behavior.
#
# DESIGN-SPACE NOTE:
#
# CTS_MIN_ROUTING_LAYER is a meaningful parameter for controlled experiments.
#
# Raising the minimum layer can force clocks away from congested lower metals
# and toward wider / lower-resistance upper layers.
#
# However, this should be changed through project_config.tcl rather than by
# rewriting the command below.
##########################################################################################

set_clock_routing_rules \
    -min_routing_layer $CTS_MIN_ROUTING_LAYER \
    -max_routing_layer $CTS_MAX_ROUTING_LAYER \
    -default_rule


##########################################################################################
# CLOCK TREE SYNTHESIS / OPTIMIZATION
#
# clock_opt is the main operation of this stage.
#
# ICC2 constructs and optimizes the physical clock network while considering
# the already placed design.
#
# Depending on the design and active constraints, clock_opt can:
#
#   - Insert clock-tree buffers / inverters
#   - Route clock-tree branches
#   - Balance clock arrival times
#   - Reduce clock skew
#   - Optimize timing around the physical clock tree
#
# A useful conceptual distinction for students is:
#
#       BEFORE CTS
#
#           clock timing is largely idealized
#
#       AFTER CTS
#
#           the clock has real physical cells, wires, and delay
#
# Therefore post-CTS timing can differ from placement-stage timing.
#
# >>> STUDENTS: DO NOT REPLACE OR REORDER THIS COMMAND <<<
##########################################################################################

clock_opt


##########################################################################################
# POST-CTS CHECKS
#
# CTS changes the physical design.
#
# In particular, clock_opt can insert additional clock-tree cells.
#
# Those newly inserted cells must:
#
#   - Receive logical VDD/VSS connections
#   - Be legally placed
#   - Remain compatible with the existing PG network
#
# The following steps verify those conditions.
##########################################################################################


##########################################################################################
# RECONNECT POWER / GROUND AFTER CTS
#
# CTS inserts clock-tree cells such as buffers and inverters.
#
# Reconnect the complete hierarchical PG-pin population so those new cells are
# attached logically to:
#
#       VDD
#       VSS
#
# This follows the same principle used after placement optimization.
##########################################################################################

# CTS inserts clock-tree cells. Reconnect their logical PG pins.
connect_pg_net -net $NDM_POWER_NET \
    [get_pins -hierarchical "*/$NDM_POWER_PORT"]

connect_pg_net -net $NDM_GROUND_NET \
    [get_pins -hierarchical "*/$NDM_GROUND_PORT"]


##########################################################################################
# POST-CTS PLACEMENT LEGALITY
#
# Verify that the placement remains legal after insertion and optimization of
# the clock tree.
#
# The detailed check is written to:
#
#       legality_post_cts.rpt
#
# inside REPORTS_DIR.
#
# This report is especially useful because CTS may insert and move clock-tree
# cells while working around:
#
#   - Existing PG preroutes
#   - Fixed SRAM macros
#   - TAP / boundary cells
#   - SAED05 placement constraints
#
# EXPECTED:
#
# No placement-legality violations.
##########################################################################################

# Verify placement and power integrity after CTS.
redirect -file "${REPORTS_DIR}/legality_post_cts.rpt" {
    check_legality -verbose
}


##########################################################################################
# POST-CTS POWER-GRID DRC
#
# Re-run PG DRC after clock-tree construction.
#
# This is particularly important in this design because the PG network
# contains prerouted ME1 geometry and stacked-via landing structures.
#
# Clock-tree cells must remain clear of those structures according to the
# SAED05 preroute-aware legalization rules.
#
# STUDENTS:
#
# A clock tree that achieves good skew but introduces PG DRC violations is
# NOT a successful CTS result.
##########################################################################################

check_pg_drc


##########################################################################################
# OUTPUTS / REPORTS
##########################################################################################


##########################################################################################
# POST-CTS GATE-LEVEL NETLIST
#
# Write the design after clock-tree synthesis to:
#
#       <DESIGN_NAME>.cts.gate.v
#
# Compared with the post-synthesis or post-placement netlist, this version
# contains the physical clock-tree cells inserted by CTS.
##########################################################################################

write_verilog \
    [file normalize "${RESULTS_DIR}/${DESIGN_NAME}.cts.gate.v"]


##########################################################################################
# POST-CTS QUALITY OF RESULTS
#
# report_qor provides a general implementation summary after CTS.
#
# Students should compare this report with the placement-stage QoR to observe
# how introducing the real clock tree affects the design.
#
# The report is written to:
#
#       <DESIGN_NAME>.clock_qor.rpt
##########################################################################################

report_qor \
    > "${REPORTS_DIR}/${DESIGN_NAME}.clock_qor.rpt"


##########################################################################################
# CLOCK SKEW REPORT
#
# report_clock_timing -type skew evaluates differences in clock arrival time
# across the clock tree.
#
# CLOCK SKEW
# ----------
#
# Ideally, all sequential elements would receive the active clock edge at
# exactly the same instant.
#
# In a real physical design, however, different clock paths contain different:
#
#   - Wire lengths
#   - Buffer delays
#   - Loads
#
# Therefore clock arrival times are not identical.
#
# Skew is the difference between those arrival times.
#
# CTS attempts to keep that difference under control while also satisfying
# timing, routing, and physical-design constraints.
#
# The report is written to:
#
#       <DESIGN_NAME>.clock_skew.rpt
#
# This is one of the most important reports for evaluating whether CTS
# successfully produced a balanced clock network.
##########################################################################################

report_clock_timing -type skew \
    > "${REPORTS_DIR}/${DESIGN_NAME}.clock_skew.rpt"
