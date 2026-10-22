##########################################################################################
# FLOORPLAN — DUAL-CORE CORTEX-M0 CMSDK + SAED05
#
# PURPOSE
# -------
# This script creates the initial physical organization of the synthesized
# dual-core Cortex-M0 system in ICC2.
#
# Top-level design:
#
#     cmsdk_mcu_system_sram_top
#
# Shared data SRAM:
#
#     8 x MEMIP1RW512x8
#     2 banks x 4 byte lanes
#
# This stage performs:
#
#   1. Floorplan creation
#   2. Official SAED05 colored-track construction
#   3. SAED05 placement/routing application-option setup
#   4. Top-level pin placement
#   5. SRAM placement keepouts
#   6. Initial floorplan placement
#   7. SRAM macro legalization
#   8. SRAM macro fixing
#
# IMPORTANT:
#
# Boundary and TAP cells are NOT inserted in this script.
#
# They are inserted in powerplan.tcl AFTER PG creation, when the SRAM macros
# already have legal, fixed locations.
#
# STUDENTS:
#
# This file contains a mixture of:
#
#   - SAED05 TECHNOLOGY REQUIREMENTS that should not be modified.
#   - FLOORPLANNING DECISIONS that may later be explored if explicitly
#     requested by the project instructions.
#
# The comments below identify which is which.
##########################################################################################


##########################################################################################
# SAED05 FLOORPLAN OPTIONS
#
# These application options come from the SAED05 reference flow.
#
# They configure technology-specific segmentation behavior used by ICC2 for
# the SAED05 physical-design environment.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

# These are taken from the SAED05 reference flow.
set_app_options \
    -name plan.flow.segment_rule \
    -value {horizontal_odd}

set_app_options \
    -name plan.flow.segment_rule \
    -value {vertical_odd}


##########################################################################################
# INITIAL FLOORPLAN
#
# initialize_floorplan defines:
#
#   - The DIE boundary
#   - The CORE-to-die offsets
#   - The orientation of the first standard-cell row
#
# The die dimensions and core offsets are defined in project_config.tcl.
#
# For the baseline implementation, the floorplan geometry is:
#
#       DIE_WIDTH_UM
#       DIE_HEIGHT_UM
#       CORE_OFFSET_X_UM
#       CORE_OFFSET_Y_UM
#
# The resulting core size is therefore controlled indirectly by those
# project-level parameters.
#
# STUDENTS:
#
# Keep the provided floorplan dimensions for the baseline implementation.
#
# Core dimensions and offsets are meaningful FLOORPLANNING PARAMETERS because
# they affect:
#
#   - Placement density
#   - Available routing area
#   - Wirelength
#   - Congestion
#   - Timing
#   - Power-grid space
#
# If the project later asks you to explore floorplan size, change the
# corresponding variables in project_config.tcl 
# You can also look at the manual page of initialize floorplan to explore other
# ways to initialize the floorplan
##########################################################################################

initialize_floorplan \
    -boundary [list \
        [list 0 0] \
        [list $DIE_WIDTH_UM $DIE_HEIGHT_UM] \
    ] \
    -core_offset [list \
        $CORE_OFFSET_X_UM \
        $CORE_OFFSET_Y_UM \
        $CORE_OFFSET_X_UM \
        $CORE_OFFSET_Y_UM \
    ] \
    -flip_first_row $SAED05_FLIP_FIRST_ROW


# Print the resulting floorplan configuration to the ICC2 log.

puts "INFO: Floorplan initialized"
puts "INFO: Die              = ${DIE_WIDTH_UM} x ${DIE_HEIGHT_UM} um"
puts "INFO: Target core      = ${CORE_WIDTH_UM} x ${CORE_HEIGHT_UM} um"
puts "INFO: Core offset X    = ${CORE_OFFSET_X_UM} um"
puts "INFO: Core offset Y    = ${CORE_OFFSET_Y_UM} um"
puts "INFO: flip_first_row   = $SAED05_FLIP_FIRST_ROW"


##########################################################################################
# SAED05 OFFICIAL COLORED TRACKS
#
# Advanced manufacturing processes may require neighboring wires on some
# layers to obey specific mask/color relationships.
#
# SAED05 therefore uses a technology-specific colored-routing structure on
# the lower metal layers.
#
# saed05_tracks.tcl contains the exact SAED05 MEI-ME5 track definitions:
#
#   MEI : nonuniform horizontal colored grid
#   ME1 : vertical
#   ME2 : horizontal
#   ME3 : vertical
#   ME4 : horizontal
#   ME5 : vertical
#
# These track definitions are TECHNOLOGY DATA, not project optimization
# parameters.
#
# >>> STUDENTS: DO NOT MODIFY OR REPLACE THESE TRACK DEFINITIONS <<<
##########################################################################################

source "${ICC_SCRIPT_DIR}/saed05_tracks.tcl"


##########################################################################################
# SAED05 PLACEMENT / ROUTING APPLICATION OPTIONS
#
# The following ICC2 options enable behavior required by the SAED05
# technology-specific placement and routing flow.
#
# They must be active BEFORE placement and related legalization operations.
#
# These are infrastructure / technology settings.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################


# -----------------------------------------------------------------------------
# DPT-AWARE ROUTING
#
# DPT = Double Patterning Technology.
#
# Enabling the color-based DPT flow tells ICC2 to honor the manufacturing
# mask/color constraints associated with the SAED05 lower metal layers.
# -----------------------------------------------------------------------------

set_app_options \
    -name route.common.color_based_dpt_flow \
    -value true


# -----------------------------------------------------------------------------
# ADVANCED PREROUTE-AWARE LEGALIZER
#
# A legalizer moves cells into physically valid positions after placement.
#
# In this flow, the legalizer must also understand already-existing physical
# structures such as prerouted power wires.
#
# These options enable the SAED05-compatible advanced legalizer and its
# prerouted-net checks.
#
# >>> STUDENTS: DO NOT MODIFY <<<
# -----------------------------------------------------------------------------

set_app_options \
    -name place.legalize.enable_advanced_legalizer \
    -value true

set_app_options \
    -name place.legalize.enable_advanced_prerouted_net_check \
    -value true

set_app_options \
    -name place.legalize.enable_prerouted_net_check \
    -value true


# -----------------------------------------------------------------------------
# PIN-COLOR-AWARE LEGALIZATION
#
# Standard-cell placement cannot be considered independently from the colored
# routing grid.
#
# These settings make ICC2 consider pin locations, mask coloring, and
# prerouted structures while legalizing cells.
#
# SAED05_PIN_COLOR_ALIGNMENT_LAYERS is defined in common_setup.tcl.
#
# These settings come from the technology flow.
#
# >>> STUDENTS: DO NOT MODIFY <<<
# -----------------------------------------------------------------------------

set_app_options \
    -name place.legalize.enable_pin_color_alignment_check \
    -value true

set_app_options \
    -name place.legalize.pin_color_alignment_layers \
    -value $SAED05_PIN_COLOR_ALIGNMENT_LAYERS

set_app_options \
    -name place.legalize.enable_absolute_distance_spacing_rule \
    -value true

set_app_options \
    -name place.legalize.pin_color_alignment_width_threshold_on_layers \
    -value {{0.5 MEI}}

set_app_options \
    -name place.legalize.avoid_pins_under_preroute_layers \
    -value {MEI ME1}

set_app_options \
    -name place.legalize.enable_variant_aware \
    -value true


# -----------------------------------------------------------------------------
# RESTRICTED MEI ROUTING
#
# MEI is an internal lower routing layer with technology-specific usage
# restrictions.
#
# Normal signal routing begins at MIN_ROUTING_LAYER, but ICC2 is allowed to
# use MEI locally when necessary to connect standard-cell pins.
#
# These settings implement that SAED05-specific behavior.
#
# >>> STUDENTS: DO NOT MODIFY <<<
# -----------------------------------------------------------------------------

set_app_options \
    -name route.common.net_min_layer_mode \
    -value hard

set_app_options \
    -name route.common.number_of_vias_under_net_min_layer \
    -value 1

set_app_options \
    -name route.common.connect_within_pins_by_layer_name \
    -value {{MEI via_wire_standard_cell_pins}}


# -----------------------------------------------------------------------------
# ADDITIONAL LEGALIZER PREROUTE KEEPOUTS REQUIRED BY SAED05
#
# These constraints reserve space around particular standard-cell pins so the
# legalizer does not place cells in configurations that conflict with
# prerouted ME1 straps or vias.
#
# The first rule targets selected FSD / clock-gating-related library cells.
#
# The second applies a small via keepout to library pins in general.
#
# These values are technology-specific.
#
# >>> STUDENTS: DO NOT MODIFY <<<
# -----------------------------------------------------------------------------

set_legalizer_preroute_keepout \
    -layer ME1 \
    -type strap \
    -keepout {0.1 0} \
    -lib_pins [get_lib_pins {*/*_FSD*/* */*_CKG*/*}]

set_legalizer_preroute_keepout \
    -layer ME1 \
    -type via \
    -keepout {0.05 0.05} \
    -lib_pins [get_lib_pins */*/*]


##########################################################################################
# SIGNAL ROUTING LAYER LIMITS
#
# Restrict normal signal routing to the layer range defined in
# project_config.tcl:
#
#       MIN_ROUTING_LAYER
#       MAX_ROUTING_LAYER
#
# For the baseline configuration this is:
#
#       ME1 -> ME10
#
# Layers outside this range are ignored for normal signal routing.
#
# STUDENTS:
#
# Routing-layer limits can affect congestion and routing quality, but keep the
# provided range for the baseline flow.
#
# If a routing-layer experiment is later requested, modify the project-level
# variables rather than this command.
##########################################################################################

set_ignored_layers \
    -min_routing_layer $MIN_ROUTING_LAYER \
    -max_routing_layer $MAX_ROUTING_LAYER

puts "INFO: Signal routing range = $MIN_ROUTING_LAYER -> $MAX_ROUTING_LAYER"


##########################################################################################
# POWER / GROUND NET DEFINITIONS
#
# The design requires explicit logical power and ground nets.
#
# NDM_POWER_NET and NDM_GROUND_NET are defined in common_setup.tcl as:
#
#       VDD
#       VSS
#
# If either net does not already exist, ICC2 creates it and identifies it as a
# power or ground net.
#
# The net_type attributes reinforce their intended physical meaning.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

if {[sizeof_collection [get_nets -quiet $NDM_POWER_NET]] == 0} {
    create_net -power $NDM_POWER_NET
}

if {[sizeof_collection [get_nets -quiet $NDM_GROUND_NET]] == 0} {
    create_net -ground $NDM_GROUND_NET
}


set_attribute \
    [get_nets $NDM_POWER_NET] \
    net_type power

set_attribute \
    [get_nets $NDM_GROUND_NET] \
    net_type ground


##########################################################################################
# INITIAL POWER / GROUND LOGICAL CONNECTIONS
#
# Connect the logical VDD and VSS nets to matching power and ground pins
# throughout the hierarchy.
#
# At this stage, these commands establish LOGICAL PG connectivity.
#
# The actual physical power-distribution network — rings, meshes, straps, and
# rails — will be created later in powerplan.tcl.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

connect_pg_net \
    -net $NDM_POWER_NET \
    [get_pins -hierarchical "*/$NDM_POWER_PORT"]

connect_pg_net \
    -net $NDM_GROUND_NET \
    [get_pins -hierarchical "*/$NDM_GROUND_PORT"]


##########################################################################################
# TOP-LEVEL PIN PLACEMENT
#
# The input and output ports of the design must receive physical positions
# along the die boundary.
#
# The baseline arrangement follows the general structure used by the SAED05
# reference flow:
#
#       Normal inputs  : ME5, side 2
#       Normal outputs : ME5, side 4
#       Clock ports    : ME7, side 2
#
# Pin placement can affect routing congestion and timing because it determines
# where external signals enter and leave the block.
#
# STUDENTS:
#
# Keep this configuration for the baseline implementation.
#
# Pin positions are legitimate FLOORPLANNING DESIGN CHOICES and may be useful
# in later experiments, but only modify them when explicitly instructed.
##########################################################################################

set ALL_INPUT_PORTS  [all_inputs]
set ALL_OUTPUT_PORTS [all_outputs]


# -----------------------------------------------------------------------------
# INPUT PORTS
#
# Place all input ports on side 2 using ME5.
# -----------------------------------------------------------------------------

if {[sizeof_collection $ALL_INPUT_PORTS] > 0} {

    set_individual_pin_constraints \
        -ports $ALL_INPUT_PORTS \
        -allowed_layers {ME5} \
        -sides {2} \
        -pin_spacing 15 \
        -width 0.11 \
        -length 0.11
}


# -----------------------------------------------------------------------------
# OUTPUT PORTS
#
# Place all output ports on side 4 using ME5.
# -----------------------------------------------------------------------------

if {[sizeof_collection $ALL_OUTPUT_PORTS] > 0} {

    set_individual_pin_constraints \
        -ports $ALL_OUTPUT_PORTS \
        -allowed_layers {ME5} \
        -sides {4} \
        -pin_spacing 20 \
        -width 0.11 \
        -length 0.11
}


# -----------------------------------------------------------------------------
# CLOCK PORTS
#
# Ports whose names match *CLK* receive separate constraints and are allowed
# on the higher ME7 layer.
#
# This lets the physical clock connections enter the block separately from
# most other signal pins.
# -----------------------------------------------------------------------------

set CLOCK_PORTS \
    [get_ports -quiet *CLK*]

if {[sizeof_collection $CLOCK_PORTS] > 0} {

    set_individual_pin_constraints \
        -ports $CLOCK_PORTS \
        -allowed_layers {ME7} \
        -sides {2} \
        -pin_spacing 20 \
        -width 0.11 \
        -length 0.11
}


# Ask ICC2 to place the constrained top-level pins.

place_pins -self


##########################################################################################
# SRAM MACRO CHECK
#
# Re-identify the hard SRAM macros after floorplan initialization.
#
# The design is expected to contain exactly SRAM_MACRO_COUNT instances of
# SRAM_MACRO_REF.
#
# For the provided project:
#
#       SRAM_MACRO_REF   = MEMIP1RW512x8
#       SRAM_MACRO_COUNT = 8
#
# The script stops immediately if the expected memory architecture is not
# present.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

set SRAM_MACROS \
    [get_cells -hierarchical -filter "ref_name == $SRAM_MACRO_REF"]

set sram_count \
    [sizeof_collection $SRAM_MACROS]


puts "INFO: Floorplan found $sram_count instances of $SRAM_MACRO_REF"


if {$sram_count != $SRAM_MACRO_COUNT} {
    error "Expected $SRAM_MACRO_COUNT SRAM macros, found $sram_count"
}


# Print the physical dimensions of every SRAM macro.
#
# This is useful when inspecting the floorplan and when considering possible
# macro arrangements.

puts "INFO: SRAM macro dimensions"

foreach_in_collection m $SRAM_MACROS {

    puts "[get_object_name $m] \
width=[get_attribute $m width] \
height=[get_attribute $m height]"
}


##########################################################################################
# SRAM PLACEMENT KEEPOUT
#
# Standard cells should not be placed immediately against the boundaries of
# hard SRAM macros.
#
# A HARD keepout margin is therefore created around every SRAM.
#
# The baseline keepout is derived directly from the SAED05 placement site:
#
#       Horizontal keepout = 20 placement sites
#       Vertical keepout   = 5 standard-cell row heights
#
# Therefore:
#
#       SRAM_KO_X = site width  x 20
#       SRAM_KO_Y = site height x 5
#
# This relationship follows the SAED05 reference recommendation.
#
# IMPORTANT:
#
# This executable keepout uses SRAM_KO_X and SRAM_KO_Y calculated from the
# technology placement site.
#
# It is separate from the SRAM_KEEPOUT_UM project variable printed later in
# the summary.
#
# >>> STUDENTS: DO NOT MODIFY THIS TECHNOLOGY-BASED KEEPOUT <<<
##########################################################################################

set site_W [get_attribute [get_site_defs unit] width]
set site_H [get_attribute [get_site_defs unit] height]

set SRAM_KO_X [expr {$site_W * 20.0}]
set SRAM_KO_Y [expr {$site_H * 5.0}]

create_keepout_margin \
    $SRAM_MACROS \
    -type hard \
    -outer [list \
        $SRAM_KO_X \
        $SRAM_KO_Y \
        $SRAM_KO_X \
        $SRAM_KO_Y \
    ]


##########################################################################################
# OPTIONAL MANUAL SRAM PLACEMENT
#
# The eight SRAM macros are important floorplanning objects because they are
# much larger than standard cells and strongly influence:
#
#   - Standard-cell placement
#   - Routing congestion
#   - Wirelength
#   - Timing
#   - Power-distribution geometry
#
# By default, no manual locations are specified here.
#
# ICC2 therefore determines the SRAM positions during the following
# floorplan-placement stage.
#
# STUDENTS:
#
# >>> THIS IS AN INTENDED DESIGN-SPACE EXPLORATION POINT <<<
#
# If the project asks you to experiment with macro placement, this is where
# explicit SRAM locations/orientations can be added.
#
# A manual arrangement should still:
#
#   - Stay inside the core.
#   - Respect macro keepouts.
#   - Remain legal.
#   - Leave adequate room for routing and PG structures.
#
##########################################################################################




puts "INFO: Floorplan found $sram_count instances of $SRAM_MACRO_REF"


if {$sram_count != $SRAM_MACRO_COUNT} {
    error "Expected $SRAM_MACRO_COUNT SRAM macros, found $sram_count"
}


# Print the physical dimensions of every SRAM macro.
#
# This is useful when inspecting the floorplan and when considering possible
# macro arrangements.

puts "INFO: SRAM macro dimensions"

foreach_in_collection m $SRAM_MACROS {

    puts "[get_object_name $m] \
width=[get_attribute $m width] \
height=[get_attribute $m height]"
}


##########################################################################################
# SRAM PLACEMENT KEEPOUT
#
# Standard cells should not be placed immediately against the boundaries of
# hard SRAM macros.
#
# A HARD keepout margin is therefore created around every SRAM.
#
# The baseline keepout is derived directly from the SAED05 placement site:
#
#       Horizontal keepout = 20 placement sites
#       Vertical keepout   = 5 standard-cell row heights
#
# Therefore:
#
#       SRAM_KO_X = site width  x 20
#       SRAM_KO_Y = site height x 5
#
# This relationship follows the SAED05 reference recommendation.
#
# IMPORTANT:
#
# This executable keepout uses SRAM_KO_X and SRAM_KO_Y calculated from the
# technology placement site.
#
# It is separate from the SRAM_KEEPOUT_UM project variable printed later in
# the summary.
#
# >>> STUDENTS: DO NOT MODIFY THIS TECHNOLOGY-BASED KEEPOUT <<<
##########################################################################################

set site_W [get_attribute [get_site_defs unit] width]
set site_H [get_attribute [get_site_defs unit] height]

set SRAM_KO_X [expr {$site_W * 20.0}]
set SRAM_KO_Y [expr {$site_H * 5.0}]

create_keepout_margin \
    $SRAM_MACROS \
    -type hard \
    -outer [list \
        $SRAM_KO_X \
        $SRAM_KO_Y \
        $SRAM_KO_X \
        $SRAM_KO_Y \
    ]


##########################################################################################
# OPTIONAL MANUAL SRAM PLACEMENT
#
# The eight SRAM macros are important floorplanning objects because they are
# much larger than standard cells and strongly influence:
#
#   - Standard-cell placement
#   - Routing congestion
#   - Wirelength
#   - Timing
#   - Power-distribution geometry
#
# By default, no manual locations are specified here.
#
# ICC2 therefore determines the SRAM positions during the following
# floorplan-placement stage.
#
# STUDENTS:
#
# >>> THIS IS AN INTENDED DESIGN-SPACE EXPLORATION POINT <<<
#
# If the project asks you to experiment with macro placement, this is where
# explicit SRAM locations/orientations can be added.
#
# A manual arrangement should still:
#
#   - Stay inside the core.
#   - Respect macro keepouts.
#   - Remain legal.
#   - Leave adequate room for routing and PG structures.
#
##########################################################################################





# ============================================================
# OPTIONAL MANUAL SRAM PLACEMENT
# ============================================================

# SRAM geometry
set SRAM_W_UM 40.176
set SRAM_H_UM 71.736

# SRAM positions and orientations
set SRAM_X_UM {1.176 43.512 98.184 140.520}
set SRAM_Y_UM {1.680 78.456}
set SRAM_ORIENT {MY MY R0 R0}

# SRAM hard keepout dimensions
set SRAM_KO_X_UM 0.480
set SRAM_KO_Y_UM 0.840

# Additional clearance from keepout boundaries
set PB_CLEARANCE_UM 0.120

# ------------------------------------------------------------
# 1. Calculate narrow channel boundaries
# ------------------------------------------------------------

set GAP_LEFT_X0 [expr {
    $CORE_OFFSET_X_UM +
    [lindex $SRAM_X_UM 0] +
    $SRAM_W_UM +
    $SRAM_KO_X_UM +
    $PB_CLEARANCE_UM
}]

set GAP_LEFT_X1 [expr {
    $CORE_OFFSET_X_UM +
    [lindex $SRAM_X_UM 1] -
    $SRAM_KO_X_UM -
    $PB_CLEARANCE_UM
}]

set GAP_RIGHT_X0 [expr {
    $CORE_OFFSET_X_UM +
    [lindex $SRAM_X_UM 2] +
    $SRAM_W_UM +
    $SRAM_KO_X_UM +
    $PB_CLEARANCE_UM
}]

set GAP_RIGHT_X1 [expr {
    $CORE_OFFSET_X_UM +
    [lindex $SRAM_X_UM 3] -
    $SRAM_KO_X_UM -
    $PB_CLEARANCE_UM
}]

# ------------------------------------------------------------
# 2. Create selective placement blockages
# ------------------------------------------------------------

foreach bank {0 1} y $SRAM_Y_UM {

    set row_y0 [expr {
        $CORE_OFFSET_Y_UM +
        $y +
        $SRAM_KO_Y_UM +
        $PB_CLEARANCE_UM
    }]

    set row_y1 [expr {
        $CORE_OFFSET_Y_UM +
        $y +
        $SRAM_H_UM -
        $SRAM_KO_Y_UM -
        $PB_CLEARANCE_UM
    }]

    create_placement_blockage \
        -name FP_GAP_LEFT_$bank \
        -type hard \
        -boundary [list \
            [list $GAP_LEFT_X0 $row_y0] \
            [list $GAP_LEFT_X1 $row_y1]]

    create_placement_blockage \
        -name FP_GAP_RIGHT_$bank \
        -type hard \
        -boundary [list \
            [list $GAP_RIGHT_X0 $row_y0] \
            [list $GAP_RIGHT_X1 $row_y1]]
}

# ------------------------------------------------------------
# 3. Place and fix all eight SRAM macros
# ------------------------------------------------------------

foreach bank {0 1} y $SRAM_Y_UM {

    foreach lane {0 1 2 3} \
        x $SRAM_X_UM \
        orient $SRAM_ORIENT {

        set macro [get_cells \
            u_data_sram/u_sram_b${bank}_l${lane}]

        set x_abs [expr {$CORE_OFFSET_X_UM + $x}]
        set y_abs [expr {$CORE_OFFSET_Y_UM + $y}]

        set_cell_location \
            -coordinates [list $x_abs $y_abs] \
            -orientation $orient \
            -fixed $macro
    }
}









##########################################################################################
# SRAM PLACEMENT KEEPOUT
#
# Standard cells should not be placed immediately against the boundaries of
# hard SRAM macros.
#
# A HARD keepout margin is therefore created around every SRAM.
#
# The baseline keepout is derived directly from the SAED05 placement site:
#
#       Horizontal keepout = 20 placement sites
#       Vertical keepout   = 5 standard-cell row heights
#
# Therefore:
#
#       SRAM_KO_X = site width  x 20
#       SRAM_KO_Y = site height x 5
#
# This relationship follows the SAED05 reference recommendation.
#
# IMPORTANT:
#
# This executable keepout uses SRAM_KO_X and SRAM_KO_Y calculated from the
# technology placement site.
#
# It is separate from the SRAM_KEEPOUT_UM project variable printed later in
# the summary.
#
# >>> STUDENTS: DO NOT MODIFY THIS TECHNOLOGY-BASED KEEPOUT <<<
##########################################################################################

set site_W [get_attribute [get_site_defs unit] width]
set site_H [get_attribute [get_site_defs unit] height]

set SRAM_KO_X [expr {$site_W * 20.0}]
set SRAM_KO_Y [expr {$site_H * 5.0}]

create_keepout_margin \
    $SRAM_MACROS \
    -type hard \
    -outer [list \
        $SRAM_KO_X \
        $SRAM_KO_Y \
        $SRAM_KO_X \
        $SRAM_KO_Y \
    ]


##########################################################################################
# OPTIONAL MANUAL SRAM PLACEMENT
#
# The eight SRAM macros are important floorplanning objects because they are
# much larger than standard cells and strongly influence:
#
#   - Standard-cell placement
#   - Routing congestion
#   - Wirelength
#   - Timing
#   - Power-distribution geometry
#
# By default, no manual locations are specified here.
#
# ICC2 therefore determines the SRAM positions during the following
# floorplan-placement stage.
#
# STUDENTS:
#
# >>> THIS IS AN INTENDED DESIGN-SPACE EXPLORATION POINT <<<
#
# If the project asks you to experiment with macro placement, this is where
# explicit SRAM locations/orientations can be added.
#
# A manual arrangement should still:
#
#   - Stay inside the core.
#   - Respect macro keepouts.
#   - Remain legal.
#   - Leave adequate room for routing and PG structures.
#
##########################################################################################




# ============================================================
# OPTIONAL MANUAL SRAM PLACEMENT
# ============================================================

# SRAM geometry
set SRAM_W_UM 40.176
set SRAM_H_UM 71.736

# Symmetric SRAM arrangement
set SRAM_X_UM {1.176 43.512 98.184 140.520}
set SRAM_Y_UM {1.680 78.456}
set SRAM_ORIENT {MY MY R0 R0}

# Manual SRAM placement
foreach bank {0 1} y $SRAM_Y_UM {
    foreach lane {0 1 2 3} \
        x $SRAM_X_UM \
        orient $SRAM_ORIENT {

        set macro [get_cells \
            u_data_sram/u_sram_b${bank}_l${lane}]

        set x_abs [expr {$CORE_OFFSET_X_UM + $x}]
        set y_abs [expr {$CORE_OFFSET_Y_UM + $y}]

        set_cell_location \
            -coordinates [list $x_abs $y_abs] \
            -orientation $orient \
            -fixed $macro
    }
}

# Narrow gaps between SRAM pairs
set GAP_LEFT_X0 [expr {
    $CORE_OFFSET_X_UM +
    [lindex $SRAM_X_UM 0] +
    $SRAM_W_UM
}]

set GAP_LEFT_X1 [expr {
    $CORE_OFFSET_X_UM +
    [lindex $SRAM_X_UM 1]
}]

set GAP_RIGHT_X0 [expr {
    $CORE_OFFSET_X_UM +
    [lindex $SRAM_X_UM 2] +
    $SRAM_W_UM
}]

set GAP_RIGHT_X1 [expr {
    $CORE_OFFSET_X_UM +
    [lindex $SRAM_X_UM 3]
}]

# Hard blockages in narrow SRAM channels
foreach bank {0 1} y $SRAM_Y_UM {

    set row_y0 [expr {$CORE_OFFSET_Y_UM + $y}]
    set row_y1 [expr {$row_y0 + $SRAM_H_UM}]

    create_placement_blockage \
        -name FP_GAP_LEFT_$bank \
        -type hard \
        -boundary [list \
            [list $GAP_LEFT_X0 $row_y0] \
            [list $GAP_LEFT_X1 $row_y1]]

    create_placement_blockage \
        -name FP_GAP_RIGHT_$bank \
        -type hard \
        -boundary [list \
            [list $GAP_RIGHT_X0 $row_y0] \
            [list $GAP_RIGHT_X1 $row_y1]]
}







##########################################################################################
# INITIAL FLOORPLAN PLACEMENT
#
# This is NOT the final standard-cell placement.
#
# At this point the main objective is to establish a reasonable preliminary
# physical organization and, especially, obtain legal locations for the hard
# SRAM macros before the power-distribution network is constructed.
#
# plan.macro.style = freeform
#
# allows ICC2 flexibility in arranging macros rather than forcing a more rigid
# macro-placement style. 
# You can explore this variable for macro placement
#
# create_placement -floorplan -timing_driven
#
# performs floorplan-level placement while considering timing information.
#
##########################################################################################

set_app_options \
    -name plan.macro.style \
    -value freeform


create_placement \
    -floorplan \
    -timing_driven


##########################################################################################
# MACRO LEGALIZATION
#
# The previous placement step may produce candidate macro positions.
#
# This incremental placement operation specifically performs macro
# legalization so that the SRAMs satisfy physical placement requirements.
#
# The macros must be legal before they are fixed and before the PG structure
# is created around them.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

create_placement \
    -floorplan \
    -incremental \
    -from macro_legalization


##########################################################################################
# INITIAL STANDARD-CELL LEGALIZATION
#
# legalize_placement moves cells as necessary to satisfy basic placement
# legality requirements.
#
# This only provides a PRELIMINARY legal floorplan.
#
# Standard cells remain movable and will later be placed and legalized again
# after:
#
#   - Power-grid creation
#   - Boundary-cell insertion
#   - TAP-cell insertion
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

legalize_placement


##########################################################################################
# INITIAL LEGALITY CHECK
#
# Verify that the preliminary floorplan satisfies ICC2 placement legality
# requirements.
#
# The verbose report is useful for diagnosing overlaps, off-grid cells, or
# other placement problems.
#
# >>> STUDENTS: PAY ATTENTION TO THE LOG OUTPUT HERE <<<
##########################################################################################

check_legality -verbose


##########################################################################################
# FIX SRAM MACROS
#
# Once the SRAMs have legal positions, they are made FIXED.
#
# A fixed macro cannot be moved by subsequent placement operations.
#
# The locations of all SRAMs must be fixed BEFORE:
#
#   - PG creation
#   - Boundary insertion
#   - TAP insertion
#
# This is especially important because:
#
#       create_tap_cells -skip_fixed_cells
#
# later needs to recognize the hard SRAM footprints and avoid placing TAP
# cells inside them.
#
# The script also verifies that every SRAM was successfully fixed.
#
# >>> STUDENTS: DO NOT REMOVE OR BYPASS THIS STEP <<<
##########################################################################################

set SRAM_MACROS \
    [get_cells -hierarchical -filter "ref_name == $SRAM_MACRO_REF"]


set_fixed_objects $SRAM_MACROS


foreach_in_collection m $SRAM_MACROS {

    if {![get_attribute $m is_fixed]} {
        error "SRAM macro is not fixed: [get_object_name $m]"
    }

    puts "INFO: SRAM fixed: [get_object_name $m] \
bbox=[get_attribute $m bbox]"
}


##########################################################################################
# FINAL FLOORPLAN-STAGE POWER / GROUND RECONNECT
#
# Reconnect VDD and VSS after the floorplan and macro-placement operations.
#
# This ensures the logical PG connections are current before powerplan.tcl
# creates the physical PG structures.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

connect_pg_net \
    -net $NDM_POWER_NET \
    [get_pins -hierarchical "*/$NDM_POWER_PORT"]

connect_pg_net \
    -net $NDM_GROUND_NET \
    [get_pins -hierarchical "*/$NDM_GROUND_PORT"]


##########################################################################################
# FLOORPLAN SUMMARY
#
# Print a concise summary of the state of the physical design at the end of
# the floorplan stage.
#
# At this point:
#
#   - The die/core floorplan exists.
#   - Colored routing tracks exist.
#   - Top-level pins are placed.
#   - SRAM macros are legal and fixed.
#   - SRAM keepouts exist.
#
# However:
#
#   - Boundary cells have NOT yet been inserted.
#   - TAP cells have NOT yet been inserted.
#
# Both are intentionally deferred to powerplan.tcl.
##########################################################################################

puts ""
puts "============================================================"
puts " SAED05 FLOORPLAN COMPLETE"
puts "============================================================"
puts "SRAM macros          : [sizeof_collection $SRAM_MACROS]"
puts "SRAM keepout         : ${SRAM_KEEPOUT_UM} um"
puts "Signal routing range : $MIN_ROUTING_LAYER -> $MAX_ROUTING_LAYER"
puts "Colored layers       : $SAED05_DPT_LAYERS"
puts "Boundary cells       : NOT YET INSERTED"
puts "TAP cells            : NOT YET INSERTED"
puts "============================================================"
puts ""
