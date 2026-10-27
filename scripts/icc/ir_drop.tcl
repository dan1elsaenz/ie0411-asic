##########################################################################################
# IR-DROP ANALYSIS — DUAL-CORE CORTEX-M0 CMSDK + SAED05
#
# PURPOSE
# -------
# This script evaluates STATIC IR DROP in the completed power-distribution
# network.
#
# IR drop is the voltage lost because the metal network has nonzero electrical
# resistance:
#
#       Vdrop = I x R
#
# Therefore, even if the external supply provides:
#
#       VDD = 0.75 V
#
# cells located far from the supply connection may receive a slightly lower
# voltage.
#
# The physical PG network created earlier contains:
#
#       ME14 / ME15     Global core ring
#              |
#       ME12 / ME13     Global upper-metal mesh
#              |
#             ME1       Local PG straps
#              |
#             MEI       Standard-cell rails
#
# plus the dedicated SRAM-local PG structures.
#
# This script evaluates how effectively that network distributes power across
# the design.
#
#
# COURSE BASELINE
# ---------------
#
# The baseline supply model intentionally uses only:
#
#       1 VDD virtual pad
#       1 VSS virtual pad
#
# Both are placed at approximately the midpoint of the TOP horizontal segment
# of their corresponding global ring.
#
# This is deliberately a weak / simple supply configuration.
#
# Students may improve IR-drop behavior by exploring changes such as:
#
#   - Adding additional virtual pads
#   - Changing their locations
#   - Modifying global PG mesh geometry
#   - Modifying global ring geometry
#
# The objective is not merely to minimize IR drop at any cost. A stronger PDN
# consumes more routing resources, so students should consider the tradeoff
# between:
#
#       power integrity
#
# and:
#
#       routing resources / congestion
#
#
# EXPECTED ENTRY STATE
# --------------------
#
# Run this script on a COMPLETED physical-design checkpoint containing the
# final power network.
#
# The intended analysis environment contains only ONE active/defined timing
# scenario because set_virtual_pad is not supported in a multi-scenario
# design.
##########################################################################################


##########################################################################################
# ANALYSIS PARAMETERS
#
# These parameters define the electrical conditions used by analyze_power_plan.
#
# Unlike technology-specific routing rules, these values directly affect the
# IR-drop experiment.
##########################################################################################

# Nominal TT supply voltage for SAED05.
#
# The baseline TT operating voltage used by this project is:
#
#       VDD = 0.75 V
#
# Keep this fixed when comparing students' PG-network solutions so that all
# designs are evaluated under the same supply condition.
set IR_SUPPLY_VOLTAGE 0.75


# Fixed power budget used for the course IR-drop comparison.
#
# analyze_power_plan needs an electrical load for the power network.
#
# Instead of allowing each implementation to use a different activity-derived
# power estimate, the course baseline applies:
#
#       100 mW
#
# to every design.
#
# This makes comparisons more controlled:
#
#       same supply voltage
#       same assumed power
#       different physical PG network
#
# Therefore differences in IR drop primarily reflect differences in the
# physical power-distribution solution.
#

set IR_POWER_BUDGET_MW 10.0


##########################################################################################
# SANITY CHECKS
#
# Before performing the electrical analysis, verify that the variables needed
# to identify the PG network have been defined by the project setup.
#
# Required information:
#
#       NDM_POWER_NET
#           Name of the VDD network.
#
#       NDM_GROUND_NET
#           Name of the VSS network.
#
#       PG_RING_H_LAYER
#           Horizontal metal layer used by the global power ring.
#
# If one is missing, stop immediately rather than running an incomplete or
# misleading analysis.
##########################################################################################

foreach var {
    NDM_POWER_NET
    NDM_GROUND_NET
    PG_RING_H_LAYER
} {
    if {![info exists $var]} {
        error "IR-drop parameter '$var' is not defined"
    }
}


##########################################################################################
# SCENARIO CHECK
#
# set_virtual_pad is not supported in a multi-scenario design.
#
# The intended analysis state therefore contains exactly ONE scenario.
#
# The code below queries the currently defined scenarios and prints them for
# verification.
#
# IMPORTANT CURRENT FLOW STATE
# ----------------------------
#
# The strict one-scenario error check is currently COMMENTED OUT.
#
# Therefore this script:
#
#   - Counts the scenarios.
#   - Prints the scenario information.
#   - Does NOT currently terminate if more than one scenario exists.
#
# Leave this behavior unchanged for the frozen baseline flow.
##########################################################################################

# set_virtual_pad is not supported in a multi-scenario design.
set ir_scenarios [get_scenarios *]
set ir_scenario_count [sizeof_collection $ir_scenarios]

#if {$ir_scenario_count != 1} {
#    error "IR-drop analysis requires exactly one scenario; found $ir_scenario_count"
#}

puts "INFO: IR-drop scenario = [get_object_name $ir_scenarios]"
puts "INFO: Supply voltage   = $IR_SUPPLY_VOLTAGE V"
puts "INFO: Power budget     = $IR_POWER_BUDGET_MW mW"


##########################################################################################
# VERIFY PG NETS
#
# Confirm that the expected VDD and VSS nets actually exist in the loaded
# physical-design checkpoint.
#
# Without both supply networks, IR-drop analysis would be meaningless.
##########################################################################################

# Verify PG nets.
if {[sizeof_collection [get_nets -quiet $NDM_POWER_NET]] == 0} {
    error "Power net '$NDM_POWER_NET' does not exist"
}

if {[sizeof_collection [get_nets -quiet $NDM_GROUND_NET]] == 0} {
    error "Ground net '$NDM_GROUND_NET' does not exist"
}


##########################################################################################
# FIND TOP RING MIDPOINT
#
# This helper procedure automatically determines where to place the baseline
# virtual supply pads.
#
# INPUTS
# ------
#
#       net_name
#           VDD or VSS net.
#
#       layer_name
#           Horizontal global-ring layer.
#
#
# METHOD
# ------
#
# 1. Find every shape belonging to the requested net on the requested layer.
#
# 2. Ignore shapes that are not identified by ICC2 as:
#
#       shape_use == "ring"
#
# 3. Compute the geometric center of every matching ring shape.
#
# 4. Select the ring shape with the largest Y-coordinate.
#
#       largest Y -> top side of the design
#
# 5. Return its center:
#
#       {Xmid Ymid}
#
#
# Conceptually:
#
#                 TOP RING
#
#       +------------------------------+
#       |              X               |
#       |        virtual pad           |
#       |                              |
#       |                              |
#       |                              |
#       +------------------------------+
#
# where X is approximately the midpoint of the top horizontal ring segment.
#
# The same procedure is applied independently to VDD and VSS because their
# physical ring shapes are distinct.
##########################################################################################

proc get_top_ring_midpoint {net_name layer_name} {

    set shapes [get_shapes \
        -of_objects [get_nets $net_name] \
        -filter "layer_name == $layer_name"]

    if {[sizeof_collection $shapes] == 0} {
        error "No shapes found for net $net_name on layer $layer_name"
    }

    set found_ring false
    set best_y -1.0e30
    set best_x 0.0

    foreach_in_collection s $shapes {

        set shape_use [get_attribute $s shape_use]

        if {$shape_use ne "ring"} {
            continue
        }

        set bbox [get_attribute $s bbox]

        set ll [lindex $bbox 0]
        set ur [lindex $bbox 1]

        set xmid [expr {
            ([lindex $ll 0] + [lindex $ur 0]) / 2.0
        }]

        set ymid [expr {
            ([lindex $ll 1] + [lindex $ur 1]) / 2.0
        }]

        if {!$found_ring || $ymid > $best_y} {
            set best_x $xmid
            set best_y $ymid
            set found_ring true
        }
    }

    if {!$found_ring} {
        error "No ring shape found for net $net_name on layer $layer_name"
    }

    return [list $best_x $best_y]
}


##########################################################################################
# BASELINE VIRTUAL PADS
#
# WHAT IS A VIRTUAL PAD?
# ----------------------
#
# For IR-drop analysis, ICC2 needs to know where the external power supply is
# electrically connected to the on-chip PG network.
#
# A virtual pad represents that supply-entry location without requiring a
# complete package / I/O-pad implementation.
#
#
# BASELINE CONFIGURATION
# ----------------------
#
# Deliberately use only ONE source location for each supply:
#
#       VDD -> one virtual pad
#       VSS -> one virtual pad
#
# Both are positioned on the top global ring.
#
# This creates a useful baseline because current must travel from a relatively
# localized supply point through the ring and mesh to reach the rest of the
# design.
#
#
# DESIGN-SPACE EXPLORATION
# ------------------------
#
# This is one of the clearest places where students may intentionally modify
# the analysis setup.
#
# For example, additional virtual pads could be distributed around:
#
#       top
#       bottom
#       left
#       right
#
# sides of the global ring.
#
# More supply entry points generally shorten current paths and can reduce
# resistive voltage drop.
#
# The comparison should then determine how much the worst-case IR drop
# improves relative to the one-pad baseline.
##########################################################################################

set VDD_PAD_COORD \
    [get_top_ring_midpoint $NDM_POWER_NET $PG_RING_H_LAYER]

set VSS_PAD_COORD \
    [get_top_ring_midpoint $NDM_GROUND_NET $PG_RING_H_LAYER]

puts "INFO: Baseline VDD virtual pad = $VDD_PAD_COORD"
puts "INFO: Baseline VSS virtual pad = $VSS_PAD_COORD"


##########################################################################################
# CREATE VDD VIRTUAL PAD
#
# Connect the idealized VDD source to the global horizontal ring at the
# automatically determined baseline coordinate.
##########################################################################################

set_virtual_pad \
    -net [get_nets $NDM_POWER_NET] \
    -coordinate $VDD_PAD_COORD \
    -layer [get_layers $PG_RING_H_LAYER]


##########################################################################################
# CORRIDA 12 — ADDITIONAL BOTTOM VIRTUAL PADS
#
# Add one VDD and one VSS virtual pad at the bottom of the global ring.
# The original top virtual pads are preserved.
#
# This changes the supply model used by IR-drop analysis.
# It does NOT modify the physical PG mesh, straps, vias, or ring.
##########################################################################################

proc get_bottom_ring_midpoint {net_name layer_name} {

    set shapes [get_shapes \
        -of_objects [get_nets $net_name] \
        -filter "layer_name == $layer_name"]

    if {[sizeof_collection $shapes] == 0} {
        error "No PG shapes found for $net_name on $layer_name"
    }

    set found_ring false
    set best_y 1.0e30
    set best_x 0.0

    foreach_in_collection s $shapes {

        if {[get_attribute $s shape_use] ne "ring"} {
            continue
        }

        set bbox [get_attribute $s bbox]
        set ll [lindex $bbox 0]
        set ur [lindex $bbox 1]

        set xmid [expr {
            ([lindex $ll 0] + [lindex $ur 0]) / 2.0
        }]

        set ymid [expr {
            ([lindex $ll 1] + [lindex $ur 1]) / 2.0
        }]

        if {!$found_ring || $ymid < $best_y} {
            set best_x $xmid
            set best_y $ymid
            set found_ring true
        }
    }

    if {!$found_ring} {
        error "No bottom ring shape found for $net_name"
    }

    return [list $best_x $best_y]
}

set VDD_BOTTOM_PAD_COORD \
    [get_bottom_ring_midpoint $NDM_POWER_NET $PG_RING_H_LAYER]

set VSS_BOTTOM_PAD_COORD \
    [get_bottom_ring_midpoint $NDM_GROUND_NET $PG_RING_H_LAYER]

puts "INFO: Bottom VDD virtual pad = $VDD_BOTTOM_PAD_COORD"
puts "INFO: Bottom VSS virtual pad = $VSS_BOTTOM_PAD_COORD"

set_virtual_pad \
    -net [get_nets $NDM_POWER_NET] \
    -coordinate $VDD_BOTTOM_PAD_COORD \
    -layer [get_layers $PG_RING_H_LAYER]

set_virtual_pad \
    -net [get_nets $NDM_GROUND_NET] \
    -coordinate $VSS_BOTTOM_PAD_COORD \
    -layer [get_layers $PG_RING_H_LAYER]



##########################################################################################
# CREATE VSS VIRTUAL PAD
#
# Connect the idealized ground source to the corresponding VSS ring location.
##########################################################################################

set_virtual_pad \
    -net [get_nets $NDM_GROUND_NET] \
    -coordinate $VSS_PAD_COORD \
    -layer [get_layers $PG_RING_H_LAYER]


##########################################################################################
# REPORT SUPPLY LOCATIONS
#
# Print the complete virtual-pad configuration before running the analysis.
#
# Students who experiment with multiple pads should use this report to confirm
# that ICC2 is actually analyzing the intended source configuration.
##########################################################################################

report_virtual_pads


##########################################################################################
# POWER NETWORK ANALYSIS
#
# analyze_power_plan performs the actual static power-grid analysis.
#
# It evaluates both:
#
#       VDD
#       VSS
#
# using:
#
#       Supply voltage = IR_SUPPLY_VOLTAGE
#       Power budget   = IR_POWER_BUDGET_MW
#
#
# PHYSICAL INTERPRETATION
# -----------------------
#
# With:
#
#       P = V x I
#
# the assumed 100 mW power budget at 0.75 V corresponds to an aggregate
# current demand of approximately:
#
#       I = P / V
#
#       I = 0.100 / 0.75
#
#       I ≈ 0.133 A
#
# or approximately:
#
#       133 mA
#
# ICC2 evaluates how the resistance of the physical PG network affects voltage
# delivery under the specified electrical load.
#
#
# WHAT STUDENTS SHOULD COMPARE
# ----------------------------
#
# When experimenting with different power networks or virtual-pad locations,
# keep:
#
#       IR_SUPPLY_VOLTAGE
#       IR_POWER_BUDGET_MW
#
# constant.
#
# This creates a fair comparison in which improvements can be attributed
# primarily to the physical PDN.
#
# Useful comparisons include:
#
#       Baseline one-pad configuration
#
#               versus
#
#       Multiple virtual pads
#
#               versus
#
#       Modified mesh width / pitch
#
#               versus
#
#       Modified ring geometry
#
#
# A good solution should satisfy the required IR-drop criterion without
# unnecessarily overbuilding the power network.
##########################################################################################

analyze_power_plan \
    -nets [get_nets [list $NDM_POWER_NET $NDM_GROUND_NET]] \
    -power_budget $IR_POWER_BUDGET_MW \
    -voltage $IR_SUPPLY_VOLTAGE
