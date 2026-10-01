##########################################################################################
# POWER PLAN — DUAL-CORE CORTEX-M0 CMSDK + SAED05
#
# PURPOSE
# -------
# This script creates the complete POWER-DISTRIBUTION NETWORK (PDN) for the
# physical implementation.
#
# The design contains:
#
#       Dual-core Cortex-M0 CMSDK system
#       8 x MEMIP1RW512x8 hard SRAM macros
#
# The power-distribution hierarchy is:
#
#       ME14 / ME15    Global core ring
#              |
#       ME12 / ME13    Global upper-metal mesh
#              |
#             ME1      Local standard-cell vertical straps
#              |
#             MEI      Standard-cell VDD/VSS rails
#
#
# SRAM power is distributed through a dedicated local structure:
#
#       ME12 / ME13 global mesh
#              |
#          ME9 / ME10 SRAM-local rings
#              |
#             ME9      SRAM connection straps
#              |
#             ME8      Hard-macro PG terminals
#
#
# WHY SO MANY METAL LEVELS?
# -------------------------
#
# A chip cannot efficiently distribute power using only the very narrow lower
# metal layers.
#
# Upper layers provide:
#
#   - Wider conductors
#   - Lower resistance
#   - Better long-distance power distribution
#
# Lower layers then deliver that power locally to the standard cells.
#
# Conceptually:
#
#       PACKAGE / CHIP SUPPLY
#              |
#         GLOBAL RING
#              |
#         GLOBAL MESH
#              |
#        LOCAL STRAPS
#              |
#      STANDARD-CELL RAILS
#              |
#          CELL PINS
#
#
# IMPORTANT FOR STUDENTS
# ----------------------
#
# This file contains three kinds of settings:
#
#   1. TECHNOLOGY REQUIREMENTS
#
#      Examples:
#        - Colored low-metal handling
#        - MEI rails
#        - Boundary-cell types
#        - TAP-cell type
#        - Body-bias connections
#
#      >>> DO NOT MODIFY <<<
#
#
#   2. VALIDATED FLOW DECISIONS
#
#      These resulted from debugging this specific SAED05 implementation.
#
#      Examples:
#        - When automatic PG vias are enabled/disabled
#        - Compiling S_top_mesh exactly once
#        - The local SRAM exclusion strategy
#
#      >>> DO NOT MODIFY UNLESS EXPLICITLY INSTRUCTED <<<
#
#
#   3. POWER-PLAN DESIGN PARAMETERS
#
#      Examples:
#        - Global ring width
#        - Global ring spacing
#        - Global mesh width
#        - Global mesh pitch
#
#      These are meaningful design-space variables because changing them can
#      affect:
#
#        - IR drop
#        - Current capacity
#        - Routing congestion
#        - Available routing resources
#        - Area available to signals
#
#      Their baseline values are defined in project_config.tcl.
#
#
##########################################################################################
# CRITICAL VALIDATED FLOW DECISIONS
##########################################################################################
#
# 1. COLORED LOW-METAL PG IS GENERATED FIRST.
#
#
# 2. plan.pgroute.disable_via_creation is TRUE only during the colored
#    low-level phase.
#
#
# 3. AUTOMATIC PG VIA CREATION IS RESTORED BEFORE generating:
#
#       ME14 / ME15 ring
#       ME12 / ME13 mesh
#       SRAM PG
#
#
# 4. S_top_mesh IS COMPILED EXACTLY ONCE.
#
#    Do not recompile it after placement.
#
#    A previous debugging experiment that recompiled it generated duplicate
#    ME12 shapes.
#
#
# 5. DO NOT ADD A SEPARATE GLOBAL ME1 -> ME12 create_pg_vias COMMAND.
#
#    compile_pg for S_top_mesh already creates the required stacked PG
#    connections between the ME12/ME13 mesh and existing lower PG shapes.
#
#    Therefore, placement and CTS must use the SAED05 preroute-aware
#    legalization rules so standard cells remain clear of the ME1 landing
#    geometry associated with those stacked vias.
#
#
# 6. DO NOT FORCE ALL ME9 -> ME10 INTERSECTIONS.
#
#    The five "missing VI9" locations reported by the strict checker are very
#    small geometric intersections.
#
#    They disappear when using:
#
#       check_pg_missing_vias -ignore_small_intersections
#
#    This indicates that they cannot physically contain legal vias.
#
#
# 7. create_cut_metals IS NOT EXECUTED HERE.
#
#    That operation belongs after filler insertion in the final flow.
#
#
# 8. Source:
#
#       scripts/icc/saed05_placement_rules.tcl
#
#    after this power plan and BEFORE placement.
#
#    If CTS is executed in a separate ICC2 session, source the same
#    placement-rules file again before CTS.
#
#
# 9. LOCAL ME1 PG STRAPS USE A MINIMUM 5.0 um EXCLUSION HALO AROUND SRAMs.
#
#    This is a design-specific validated setting.
#
#    Its purpose is to move S_top_mesh stacked-via landing structures away
#    from the SRAM perimeter, where CTS-stage PG DRC violations had appeared.
#
#
##########################################################################################
# EXPECTED ENTRY STATE
##########################################################################################
#
# Before this script begins:
#
#   - Floorplan has already been created.
#   - SAED05 colored tracks already exist.
#   - Exactly 8 SRAM macros exist.
#   - All SRAM macros have legal locations.
#   - All SRAM macros are FIXED.
#   - SRAM placement keepouts already exist.
#
# But:
#
#   - Boundary cells have NOT yet been inserted.
#   - TAP cells have NOT yet been inserted.
#
# Those cells are intentionally inserted later in THIS script, after the main
# PG geometry has been created.
#
##########################################################################################


puts ""
puts "======================================================================"
puts " SAED05 POWER PLAN"
puts "======================================================================"
puts ""


##########################################################################################
# 0. BASIC LOGICAL PG CONNECTIONS
#
# Before constructing physical metal shapes, reconnect the logical power and
# ground nets to all matching hierarchical PG pins.
#
# NDM_POWER_NET and NDM_GROUND_NET are defined in common_setup.tcl.
#
# For the baseline SAED05 configuration these correspond to VDD and VSS.
#
# This is LOGICAL connectivity.
#
# The physical rings, meshes, straps, rails, and vias are created later.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

connect_pg_net \
    -net $NDM_POWER_NET \
    [get_pins -quiet -hierarchical "*/$NDM_POWER_PORT"]

connect_pg_net \
    -net $NDM_GROUND_NET \
    [get_pins -quiet -hierarchical "*/$NDM_GROUND_PORT"]


##########################################################################################
# 1. VERIFY REQUIRED VARIABLES
#
# The power plan depends on configuration information loaded earlier from
# common_setup.tcl / project_config.tcl.
#
# Instead of failing later with a less obvious ICC2 error, verify here that
# every required variable exists.
#
# The variables include:
#
#   PG nets / ports
#       Power and ground names.
#
#   Global ring parameters
#       Layers, width, spacing, and offset.
#
#   Global mesh parameters
#       Layers, width, pitch, and offsets.
#
#   Standard-cell PG parameters
#       MEI rail information.
#
#   Local PG parameters
#       ME1 strap dimensions and pitch.
#
#   SRAM information
#       Macro type and expected count.
#
#   SAED05 technology constants
#       Site, coloring, and TAP-cell requirements.
#
# >>> STUDENTS: DO NOT MODIFY THIS VALIDATION <<<
##########################################################################################

foreach required_var {

    NDM_POWER_NET
    NDM_POWER_PORT
    NDM_GROUND_NET
    NDM_GROUND_PORT

    PG_RING_H_LAYER
    PG_RING_V_LAYER
    PG_RING_WIDTH_UM
    PG_RING_SPACING_UM
    PG_RING_OFFSET_UM

    PG_MESH_H_LAYER
    PG_MESH_V_LAYER
    PG_MESH_WIDTH_UM
    PG_MESH_PITCH_UM
    PG_MESH_H_OFFSET_UM
    PG_MESH_V_OFFSET_UM

    PG_STD_CELL_LAYER
    PG_STD_CELL_RAIL_WIDTH_UM

    PG_LOCAL_V_LAYER
    PG_LOCAL_V_WIDTH_UM
    PG_LOCAL_V_PITCH_UM
    PG_LOCAL_V_OFFSET_UM
    PG_LOCAL_EDGE_EXPAND_UM

    SRAM_MACRO_REF
    SRAM_MACRO_COUNT

    SAED05_SITE_NAME
    SAED05_DPT_LAYERS
    SAED05_PG_COLOR_ALIGNMENT_LAYERS
    SAED05_TAP_MAX_SPACING_UM

} {

    if {![info exists $required_var]} {

        error "Required power-plan variable '$required_var' is not defined"
    }
}


##########################################################################################
# 2. VERIFY SRAM MACROS
#
# The hard SRAM macros were placed and FIXED during floorplan.tcl.
#
# Before PG generation:
#
#   1. Find every SRAM instance.
#   2. Confirm the expected number exists.
#   3. Print its bounding box.
#   4. Confirm that it is fixed.
#
# Why must SRAMs already be fixed?
#
# Power rings, straps, TAP cells, and other physical structures will be built
# around their positions. Moving a macro afterward could invalidate those
# structures.
#
# For this project:
#
#       Expected SRAM count = 8
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

set SRAM_MACROS \
    [get_cells -quiet -hierarchical \
        -filter "ref_name == $SRAM_MACRO_REF"]

set SRAM_COUNT \
    [sizeof_collection $SRAM_MACROS]


puts "INFO: SRAM macros found = $SRAM_COUNT"


if {$SRAM_COUNT != $SRAM_MACRO_COUNT} {

    error "Expected $SRAM_MACRO_COUNT SRAM macros, found $SRAM_COUNT"
}


foreach_in_collection m $SRAM_MACROS {

    set mname \
        [get_object_name $m]

    set mfixed \
        [get_attribute $m is_fixed]


    puts "INFO: SRAM $mname"
    puts "      bbox     = [get_attribute $m bbox]"
    puts "      fixed    = $mfixed"


    if {!$mfixed} {

        error "SRAM macro $mname must be fixed before PG generation"
    }
}


##########################################################################################
# 3. VERIFY CLEAN PRE-PG PHYSICAL-CELL STATE
#
# Boundary and TAP cells must NOT already exist at this point.
#
# This script expects to begin from the clean post-floorplan checkpoint.
#
# Why check?
#
# If the script were accidentally executed twice, duplicate TAP or boundary
# cells could be inserted and produce a corrupted physical design.
#
# Therefore the flow stops if either type is already present.
#
# >>> STUDENTS: DO NOT BYPASS THIS CHECK <<<
##########################################################################################

set PRE_TAPS \
    [get_cells -quiet -hierarchical \
        -filter {ref_name =~ *TAP*}]

set PRE_ECAP \
    [get_cells -quiet -hierarchical \
        -filter {ref_name =~ *ECAP*}]


puts ""
puts "INFO: TAP cells before power planning  = [sizeof_collection $PRE_TAPS]"
puts "INFO: ECAP cells before power planning = [sizeof_collection $PRE_ECAP]"


if {[sizeof_collection $PRE_TAPS] != 0} {

    error "TAP cells already exist. Start from the clean post-floorplan checkpoint."
}


if {[sizeof_collection $PRE_ECAP] != 0} {

    error "Boundary cells already exist. Start from the clean post-floorplan checkpoint."
}


##########################################################################################
# 4. SAED05 PG COLORING OPTIONS
#
# SAED05 uses double-patterned / colored lower metal layers.
#
# The PG router must therefore preserve the technology's required color
# relationships while creating power structures.
#
# These are TECHNOLOGY-SPECIFIC settings.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

set_app_options \
    -name plan.pgroute.always_align_track_color_layers \
    -value $SAED05_PG_COLOR_ALIGNMENT_LAYERS


set_app_options \
    -name plan.pgroute.color_metal_cut_internally_for_drc \
    -value {metal}


##########################################################################################
# 5. MEI PG REGION
#
# The lowest standard-cell PG rails are built on MEI.
#
# SAED05 requires that the MEI PG region NOT extend completely to the
# top/bottom block edges because of the boundary-cell architecture.
#
# The reference flow therefore contracts the region by:
#
#       1/2 of one standard-cell site height
#
# The site height comes directly from the SAED05 technology database.
#
# This is TECHNOLOGY-SPECIFIC geometry.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

set SAED05_SITE_HEIGHT \
    [get_attribute \
        [get_site_defs $SAED05_SITE_NAME] \
        height]


set MEI_HALF_SITE \
    [expr {$SAED05_SITE_HEIGHT / 2.0}]


puts ""
puts "INFO: site height = $SAED05_SITE_HEIGHT"
puts "INFO: MEI half-site contraction = $MEI_HALF_SITE"


create_pg_region PG_MEI \
    -poly [get_attribute [get_core_area] bbox] \
    -expand "-${MEI_HALF_SITE} -0"


##########################################################################################
# 6. DISABLE AUTOMATIC PG VIA CREATION FOR COLORED LOW-METAL PHASE
#
# During creation of the colored MEI / ME1 structures, ICC2's normal
# automatic PG-via insertion is temporarily disabled.
#
# This gives the flow explicit control over the color-aware MEI->ME1
# connection.
#
# CRITICAL:
#
# Automatic PG-via generation is restored later BEFORE the upper-metal mesh
# is built.
#
# >>> STUDENTS: DO NOT MOVE OR REMOVE THIS COMMAND <<<
##########################################################################################

set_app_options \
    -name plan.pgroute.disable_via_creation \
    -value true


##########################################################################################
# 7. MEI STANDARD-CELL RAILS
#
# MEI contains the local horizontal VDD/VSS rails that directly distribute
# power to standard cells.
#
# SAED05 recommended configuration:
#
#       Layer      = MEI
#       Mask       = mask_one
#       Rail width = 0.024 um
#
# The actual rail-width parameter comes from project configuration:
#
#       PG_STD_CELL_RAIL_WIDTH_UM
#
# SRAM macros are blocked from this rail strategy because their power
# distribution is handled separately using their dedicated upper-metal PG
# terminals.
#
# compile_pg turns the abstract pattern + strategy into actual PG geometry.
#
# >>> STUDENTS: TREAT THIS AS TECHNOLOGY SETUP, NOT AN EXPERIMENTAL KNOB <<<
##########################################################################################

create_pg_std_cell_conn_pattern P_MEI_rail \
    -layers [list $PG_STD_CELL_LAYER] \
    -rail_width {@wtop @wbottom} \
    -parameters {wtop wbottom} \
    -rail_mask mask_one


set_pg_strategy S_MEI_rail \
    -pg_regions {PG_MEI} \
    -pattern [list \
        [list name: P_MEI_rail] \
        [list nets: [list \
            $NDM_GROUND_NET \
            $NDM_POWER_NET \
        ]] \
        [list parameters: [list \
            $PG_STD_CELL_RAIL_WIDTH_UM \
            $PG_STD_CELL_RAIL_WIDTH_UM \
        ]] \
    ] \
    -blockage [list \
        [list \
            [list layers: $PG_STD_CELL_LAYER] \
            [list macros: $SRAM_MACROS] \
        ] \
    ]


compile_pg \
    -strategies {S_MEI_rail} \
    -ignore_drc


##########################################################################################
# 8. ME1 LOCAL VERTICAL PG STRAPS
#
# MEI rails are very local structures. They must connect upward into a more
# widely spaced local distribution network.
#
# ME1 therefore provides vertical VDD/VSS straps across the standard-cell
# region.
#
# SAED05 recommended baseline:
#
#       width  = 0.024 um
#       pitch  = 10.032 um
#       offset = 0.012 um
#
# PG_LOCAL_V_WIDTH_UM, PG_LOCAL_V_PITCH_UM, and PG_LOCAL_V_OFFSET_UM contain
# the baseline values.
#
# Although width and pitch are normally meaningful PDN design parameters,
# these lower-metal values are closely tied to the SAED05 reference flow and
# should remain fixed for the course baseline.
##########################################################################################

create_pg_mesh_pattern P_local_vertical \
    -layers [list \
        [list \
            [list vertical_layer: $PG_LOCAL_V_LAYER] \
            [list width:          $PG_LOCAL_V_WIDTH_UM] \
            [list spacing:        interleaving] \
            [list pitch:          $PG_LOCAL_V_PITCH_UM] \
            [list offset:         $PG_LOCAL_V_OFFSET_UM] \
            [list trim:           true] \
        ] \
    ]


##########################################################################################
# 9. BUILD SRAM EXCLUSION POLYGONS FOR LOCAL ME1 STRAPS
#
# WHY IS THIS NECESSARY?
#
# When S_top_mesh is compiled later, ICC2 automatically builds stacked PG-via
# ladders between the upper ME12/ME13 mesh and existing lower PG structures.
#
# Local ME1 straps therefore become possible landing locations for those
# stacked vias.
#
# During validation, remaining CTS-stage PG DRC violations appeared around
# SRAM edges approximately:
#
#       4.1 -- 4.3 um
#
# outside the macro boundaries.
#
# To keep ME1 straps—and consequently stacked-via landing structures—away
# from these macro edges, this flow enforces a MINIMUM:
#
#       5.0 um SRAM exclusion halo
#
# for LOCAL ME1 PG straps.
#
# IMPORTANT:
#
# This does NOT modify:
#
#   - SRAM physical placement keepouts
#   - SRAM-local ME9/ME10 rings
#   - Global ME12/ME13 mesh
#
# It affects ONLY local ME1 PG straps.
#
# The logic below uses whichever is larger:
#
#       PG_LOCAL_EDGE_EXPAND_UM
#
# or:
#
#       5.0 um
#
# This is a validated design-specific workaround.
#
# >>> STUDENTS: DO NOT MODIFY FOR THE BASELINE FLOW <<<
##########################################################################################

set SRAM_LOCAL_PG_HALO_UM $PG_LOCAL_EDGE_EXPAND_UM

if {$SRAM_LOCAL_PG_HALO_UM < 5.0} {
    set SRAM_LOCAL_PG_HALO_UM 5.0
}

puts "INFO: SRAM local-ME1 PG exclusion halo = $SRAM_LOCAL_PG_HALO_UM um"

set SRAM_LOCAL_PG_BLOCKAGES {}


foreach_in_collection m $SRAM_MACROS {

    set mbbox \
        [get_attribute $m bbox]

    set ll \
        [lindex $mbbox 0]

    set ur \
        [lindex $mbbox 1]


    set xmin \
        [expr {[lindex $ll 0] - $SRAM_LOCAL_PG_HALO_UM}]

    set ymin \
        [expr {[lindex $ll 1] - $SRAM_LOCAL_PG_HALO_UM}]

    set xmax \
        [expr {[lindex $ur 0] + $SRAM_LOCAL_PG_HALO_UM}]

    set ymax \
        [expr {[lindex $ur 1] + $SRAM_LOCAL_PG_HALO_UM}]


    set exclusion_poly [list \
        [list $xmin $ymin] \
        [list $xmax $ymin] \
        [list $xmax $ymax] \
        [list $xmin $ymax] \
        [list $xmin $ymin] \
    ]


    lappend SRAM_LOCAL_PG_BLOCKAGES \
        [list \
            [list layers: $PG_LOCAL_V_LAYER] \
            [list polygon: $exclusion_poly] \
        ]
}


##########################################################################################
# 10. LOCAL ME1 STRATEGY
#
# Apply the P_local_vertical pattern throughout the core for both VSS and VDD.
#
# The SRAM exclusion polygons constructed above are passed as blockages.
#
# As a result:
#
#   - ME1 PG straps are created throughout the standard-cell region.
#   - No ME1 strap enters the protected SRAM halo.
#
# compile_pg converts this strategy into actual ME1 shapes.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

set_pg_strategy S_local_vddvss \
    -core \
    -pattern [list \
        [list name: P_local_vertical] \
        [list nets: [list \
            $NDM_GROUND_NET \
            $NDM_POWER_NET \
        ]] \
    ] \
    -blockage $SRAM_LOCAL_PG_BLOCKAGES


compile_pg \
    -strategies {S_local_vddvss}


##########################################################################################
# 11. DERIVE LOW-LEVEL METAL MASK CONSTRAINTS
#
# At this point the colored MEI and ME1 power structures exist.
#
# Retrieve all VDD/VSS PG shapes and derive their mask/color constraints.
#
# If no PG shapes exist, something is fundamentally wrong with the preceding
# power-generation steps, so the flow stops.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

set LOW_PG_SHAPES \
    [get_shapes \
        -of_objects \
        [get_nets [list \
            $NDM_POWER_NET \
            $NDM_GROUND_NET \
        ]]]


if {[sizeof_collection $LOW_PG_SHAPES] == 0} {

    error "No PG shapes found before mask derivation"
}


derive_mask_constraint \
    $LOW_PG_SHAPES \
    -verbose


##########################################################################################
# 12. EXPLICIT MEI -> ME1 CONNECTION
#
# Automatic PG-via generation is intentionally disabled during this colored
# low-metal phase.
#
# Therefore, the connection between:
#
#       MEI rails
#
# and:
#
#       ME1 local straps
#
# is explicitly created here.
#
# >>> STUDENTS: DO NOT REMOVE THIS CONNECTION <<<
##########################################################################################

create_pg_vias \
    -from_layers MEI \
    -to_layers ME1 \
    -via_masters default \
    -nets [list \
        $NDM_POWER_NET \
        $NDM_GROUND_NET \
    ]


##########################################################################################
# 13. DERIVE PG / VIA MASK CONSTRAINTS
#
# The MEI->ME1 vias created above must also participate correctly in the
# colored-layer scheme.
#
# Existing PG vias are collected and their mask constraints are derived while
# following the associated pin masks.
#
# derive_pg_mask_constraint then applies the global PG color-alignment rules
# across the SAED05 double-patterned layers.
#
# >>> STUDENTS: TECHNOLOGY-SPECIFIC — DO NOT MODIFY <<<
##########################################################################################

set LOW_PG_VIAS \
    [get_vias \
        -filter \
        "(owner.name == $NDM_POWER_NET || owner.name == $NDM_GROUND_NET)"]


if {[sizeof_collection $LOW_PG_VIAS] > 0} {

    derive_mask_constraint \
        -follow_pin_mask \
        $LOW_PG_VIAS \
        -verbose
}


derive_pg_mask_constraint \
    -overwrite \
    -always_align_color_layers $SAED05_DPT_LAYERS


##########################################################################################
# 14. RESTORE NORMAL PG VIA GENERATION
#
# CRITICAL TRANSITION POINT
# -------------------------
#
# The special colored-low-metal stage is now complete.
#
# ICC2's automatic PG-via generation MUST now be restored before building the
# upper-metal power structures.
#
# This allows compile_pg for S_top_mesh to automatically construct the stacked
# vias that connect:
#
#       ME12 / ME13
#
# to existing lower PG geometry.
#
# The ME12/ME13 mesh MUST be generated AFTER this command.
#
# >>> STUDENTS: DO NOT MOVE THIS COMMAND <<<
##########################################################################################

set_app_options \
    -name plan.pgroute.disable_via_creation \
    -value false


puts ""
puts "======================================================================"
puts " COLORED LOW-METAL PG COMPLETE"
puts " AUTOMATIC PG VIA CREATION ENABLED"
puts "======================================================================"
puts ""


##########################################################################################
# 15. GLOBAL ME14 / ME15 CORE RING REGION
#
# The global power ring surrounds the core.
#
# Baseline geometry:
#
#       Core = {0 0} -> {330 290.304}
#
# The die extends approximately 15 um beyond the core on each side.
#
# The ring region is expanded from the core by:
#
#       PG_RING_OFFSET_UM
#
# The baseline 5-um expansion places the ring safely in the space between the
# core and die boundary.
#
# DESIGN-SPACE NOTE:
#
# Ring offset, width, and spacing are meaningful power-plan parameters.
#
# Changing them can influence:
#
#   - Current capacity
#   - IR drop
#   - Available routing area
#
# For the baseline implementation, use the values from project_config.tcl.
##########################################################################################

create_pg_region top_power_ring_region \
    -core \
    -expand_by_edge \
    "{{side: 1} {offset: $PG_RING_OFFSET_UM}} \
     {{side: 2} {offset: $PG_RING_OFFSET_UM}} \
     {{side: 3} {offset: $PG_RING_OFFSET_UM}} \
     {{side: 4} {offset: $PG_RING_OFFSET_UM}}"


##########################################################################################
# 16. GLOBAL CORE RING
#
# Create the chip-level VDD/VSS ring using:
#
#       Horizontal layer = PG_RING_H_LAYER
#       Vertical layer   = PG_RING_V_LAYER
#
# Baseline:
#
#       ME14 / ME15
#
# Ring width and spacing come from project_config.tcl.
#
# A wider ring normally:
#
#   + reduces resistance
#   + increases current capacity
#   - consumes more routing area
#
# Therefore ring geometry is a legitimate PDN design-space parameter when the
# project explicitly asks for power-network exploration.
##########################################################################################

create_pg_ring_pattern P_core_ring \
    -horizontal_layer   $PG_RING_H_LAYER \
    -vertical_layer     $PG_RING_V_LAYER \
    -horizontal_width   $PG_RING_WIDTH_UM \
    -vertical_width     $PG_RING_WIDTH_UM \
    -horizontal_spacing $PG_RING_SPACING_UM \
    -vertical_spacing   $PG_RING_SPACING_UM \
    -track_alignment    track


set_pg_strategy S_core_ring \
    -pg_regions {top_power_ring_region} \
    -pattern [list \
        [list name: P_core_ring] \
        [list nets: [list \
            $NDM_GROUND_NET \
            $NDM_POWER_NET \
        ]] \
    ]


compile_pg \
    -strategies {S_core_ring}


##########################################################################################
# 17. GLOBAL ME12 / ME13 MESH
#
# The global mesh distributes VDD/VSS across the entire core using wide upper
# metal layers.
#
# Baseline:
#
#       Horizontal mesh = ME12
#       Vertical mesh   = ME13
#
# Each direction uses:
#
#       PG_MESH_WIDTH_UM
#       PG_MESH_PITCH_UM
#
# plus its own offset.
#
# INTERLEAVING means VDD and VSS alternate across the mesh.
#
# The mesh extends until it reaches the outermost global ring.
#
#
# DESIGN-SPACE NOTE
# -----------------
#
# Mesh WIDTH and PITCH are among the most meaningful PDN parameters.
#
# Wider / denser mesh:
#
#   + Lower resistance
#   + Potentially lower IR drop
#   + Greater current capacity
#
# but:
#
#   - Consumes more routing resources
#   - Can increase signal-routing congestion
#
# Keep the baseline values unless the project explicitly asks you to study
# this tradeoff.
##########################################################################################

create_pg_mesh_pattern P_top_mesh \
    -layers [list \
        [list \
            [list horizontal_layer: $PG_MESH_H_LAYER] \
            [list width:             $PG_MESH_WIDTH_UM] \
            [list spacing:           interleaving] \
            [list pitch:             $PG_MESH_PITCH_UM] \
            [list offset:            $PG_MESH_H_OFFSET_UM] \
            [list trim:              true] \
        ] \
        [list \
            [list vertical_layer: $PG_MESH_V_LAYER] \
            [list width:          $PG_MESH_WIDTH_UM] \
            [list spacing:        interleaving] \
            [list pitch:          $PG_MESH_PITCH_UM] \
            [list offset:         $PG_MESH_V_OFFSET_UM] \
            [list trim:           true] \
        ] \
    ]


set_pg_strategy S_top_mesh \
    -core \
    -pattern [list \
        [list name: P_top_mesh] \
        [list nets: [list \
            $NDM_GROUND_NET \
            $NDM_POWER_NET \
        ]] \
    ] \
    -extension {{stop: outermost_ring}}


##########################################################################################
# CRITICAL — COMPILE S_top_mesh EXACTLY ONCE
#
# With automatic PG-via creation enabled, ICC2 connects the upper mesh to
# existing lower PG geometry using STACKED VIAS.
#
# This behavior is intentional.
#
# It produces the electrical path:
#
#       ME12 / ME13 global mesh
#              |
#        stacked PG vias
#              |
#             ME1
#              |
#             MEI
#              |
#       standard-cell pins
#
# DO NOT suppress these via stacks.
#
# Instead, standard-cell placement and CTS must remain clear of their lower
# landing geometry using the SAED05 preroute-aware legalizer settings.
#
# >>> DO NOT EXECUTE compile_pg FOR S_top_mesh A SECOND TIME <<<
##########################################################################################

compile_pg \
    -strategies {S_top_mesh}


##########################################################################################
# 18. VERIFY UPPER MESH EXISTS
#
# A previous incorrect flow generated ZERO upper-mesh shapes:
#
#       VDD ME12 = 0
#       VDD ME13 = 0
#       VSS ME12 = 0
#       VSS ME13 = 0
#
# The corrected validated flow produced approximately:
#
#       VDD ME12 = 14
#       VDD ME13 = 16
#       VSS ME12 = 15
#       VSS ME13 = 16
#
# Exact counts are less important than confirming that every required
# VDD/VSS layer contains actual mesh geometry.
#
# The script therefore fails only if any required count is ZERO.
#
# >>> STUDENTS: PAY ATTENTION TO THIS SANITY CHECK <<<
##########################################################################################

puts ""
puts "======================================================================"
puts " GLOBAL MESH SANITY CHECK"
puts "======================================================================"


foreach net [list $NDM_POWER_NET $NDM_GROUND_NET] {

    foreach layer [list \
        $PG_MESH_H_LAYER \
        $PG_MESH_V_LAYER \
    ] {

        set s \
            [get_shapes \
                -of_objects [get_nets $net] \
                -filter "layer.name == $layer"]

        set n \
            [sizeof_collection $s]


        puts "$net $layer count = $n"


        if {$n == 0} {

            error "Upper PG mesh missing: $net / $layer"
        }
    }
}


##########################################################################################
# 19. VERIFY CORE RING EXISTS
#
# Perform the same basic sanity check for the global ring.
#
# Both VDD and VSS must have physical shapes on both ring layers.
#
# A zero count indicates failed PG generation and immediately stops the flow.
##########################################################################################

foreach net [list $NDM_POWER_NET $NDM_GROUND_NET] {

    foreach layer [list \
        $PG_RING_H_LAYER \
        $PG_RING_V_LAYER \
    ] {

        set s \
            [get_shapes \
                -of_objects [get_nets $net] \
                -filter "layer.name == $layer"]

        set n \
            [sizeof_collection $s]


        puts "$net $layer ring-shape count = $n"


        if {$n == 0} {

            error "Core PG ring missing: $net / $layer"
        }
    }
}


##########################################################################################
# 20. SRAM PG PARAMETERS
#
# The SAED05 SRAM macros cannot simply use the MEI standard-cell rails.
#
# Their accessible long PG terminals are on:
#
#       ME8
#
# The validated SRAM power path is:
#
#       ME8 hard-macro PG terminals
#              |
#             ME9
#              |
#       ME9 / ME10 local SRAM ring
#              |
#       ME12 / ME13 global mesh
#
# SRAM ring widths and strap pitch are derived from SAED05 technology values
# rather than hard-coded absolute numbers:
#
#       ME9 width  = 20 x ME9 minimum width
#       ME10 width = 20 x ME10 minimum width
#       ME9 pitch  = 40 x ME9 routing pitch
#
# >>> STUDENTS: DO NOT MODIFY THESE DERIVATIONS <<<
##########################################################################################

set SRAM_ME9_WIDTH \
    [expr {
        [get_attribute [get_layers ME9] min_width] * 20.0
    }]


set SRAM_ME10_WIDTH \
    [expr {
        [get_attribute [get_layers ME10] min_width] * 20.0
    }]


set SRAM_ME9_PITCH \
    [expr {
        [get_attribute [get_layers ME9] pitch] * 40.0
    }]


puts ""
puts "======================================================================"
puts " SRAM POWER GRID"
puts "======================================================================"

puts "INFO: SRAM ME9 width  = $SRAM_ME9_WIDTH"
puts "INFO: SRAM ME10 width = $SRAM_ME10_WIDTH"
puts "INFO: SRAM ME9 pitch  = $SRAM_ME9_PITCH"


##########################################################################################
# 21. SRAM ME9 / ME10 RING
#
# Build an individual VDD/VSS ring around each SRAM macro.
#
#       Horizontal ring segments : ME10
#       Vertical ring segments   : ME9
#
# Each ring is offset 0.3 um from its macro.
#
# This provides a robust local power-distribution structure immediately
# surrounding each hard memory block.
#
# >>> STUDENTS: DO NOT MODIFY FOR THE BASELINE FLOW <<<
##########################################################################################

create_pg_ring_pattern P_sram_ring \
    -horizontal_layer ME10 \
    -horizontal_width $SRAM_ME10_WIDTH \
    -vertical_layer ME9 \
    -vertical_width $SRAM_ME9_WIDTH


set_pg_strategy S_sram_ring \
    -macros $SRAM_MACROS \
    -pattern [list \
        [list pattern: P_sram_ring] \
        [list nets: [list \
            $NDM_GROUND_NET \
            $NDM_POWER_NET \
        ]] \
        [list offset: {0.3}] \
    ]


set_pg_strategy_via_rule S_sram_ring_vias \
    -via_rule { \
        { \
            {{strategies: {S_sram_ring}}} \
            {via_master: default} \
        } \
    }


##########################################################################################
# 22. SRAM ME8 PIN -> ME9 STRAP CONNECTION
#
# The actual MEMIP NDM geometry exposes long PG terminals on ME8.
#
# The connection pattern therefore starts from:
#
#       pin_layer = ME8
#
# and creates:
#
#       vertical ME9 straps
#
# from those terminals toward the SRAM-local ring.
#
# The final local SRAM power path becomes:
#
#       ME8 pin -> ME9 strap -> ME9/ME10 ring
#
# >>> STUDENTS: THIS LAYER RELATIONSHIP COMES FROM THE HARD MACRO GEOMETRY <<<
##########################################################################################

create_pg_macro_conn_pattern P_sram_conn \
    -pin_conn_type long_pin \
    -layer {ME9} \
    -pin_layer {ME8} \
    -direction vertical \
    -width $SRAM_ME9_WIDTH \
    -pitch $SRAM_ME9_PITCH


set_pg_strategy S_sram_conn \
    -macros $SRAM_MACROS \
    -pattern [list \
        [list name: P_sram_conn] \
        [list nets: [list \
            $NDM_GROUND_NET \
            $NDM_POWER_NET \
        ]] \
    ] \
    -extension {{stop: innermost_ring}}


set_pg_strategy_via_rule S_sram_conn_vias \
    -via_rule { \
        { \
            {{strategies: S_sram_conn}} \
            {via_master: default} \
        } \
    }


##########################################################################################
# 23. COMPILE SRAM PG
#
# Materialize both SRAM-local PG strategies:
#
#       S_sram_ring
#       S_sram_conn
#
# After this operation each SRAM should have its local ME8/ME9/ME10 power
# infrastructure.
##########################################################################################

compile_pg \
    -strategies {S_sram_ring S_sram_conn}


##########################################################################################
# 24. CONNECT SRAM-LOCAL PG TO GLOBAL UPPER MESH
#
# The local SRAM network must now connect upward into the chip-wide mesh.
#
# Two explicit connections are created:
#
#       SRAM ME9  -> global horizontal mesh layer
#       SRAM ME10 -> global vertical mesh layer
#
# These connections are intentionally LOCALIZED through SRAM PG geometry.
#
# This validated configuration achieved:
#
#       floating hard macros = 0
#
# CRITICAL:
#
# Do NOT add the old global:
#
#       ME1 -> ME12
#
# stacked-via command here.
#
# The standard-cell lower-to-upper connectivity is already produced by
# compile_pg for S_top_mesh.
##########################################################################################

create_pg_vias \
    -from_layers ME9 \
    -to_layers $PG_MESH_H_LAYER \
    -via_masters default \
    -nets [list \
        $NDM_POWER_NET \
        $NDM_GROUND_NET \
    ]


create_pg_vias \
    -from_layers ME10 \
    -to_layers $PG_MESH_V_LAYER \
    -via_masters default \
    -nets [list \
        $NDM_POWER_NET \
        $NDM_GROUND_NET \
    ]


##########################################################################################
# 25. RECONNECT LOGICAL PG
#
# Re-run the logical VDD/VSS connection after all major PG geometry has been
# constructed.
#
# This ensures the logical PG relationships remain synchronized with the
# physical design before physical-only cells are inserted.
##########################################################################################

connect_pg_net \
    -net $NDM_POWER_NET \
    [get_pins -quiet -hierarchical "*/$NDM_POWER_PORT"]


connect_pg_net \
    -net $NDM_GROUND_NET \
    [get_pins -quiet -hierarchical "*/$NDM_GROUND_PORT"]


##########################################################################################
# 26. INSERT SAED05 BOUNDARY CELLS
#
# Boundary cells protect and correctly terminate the edges of standard-cell
# rows.
#
# SAED05 provides dedicated ECAP cells for:
#
#   - Top edge
#   - Bottom edge
#   - Left edge
#   - Right edge
#   - Outside corners
#   - Inside corners
#
# The exact cell names are technology-specific.
#
# compile_boundary_cells inserts them according to the rules below.
#
# >>> STUDENTS: DO NOT CHANGE THESE LIBRARY CELLS <<<
##########################################################################################

set_boundary_cell_rules \
    -top_boundary_cells \
        */SAEDSHT05_ECAP_T_1 \
    -bottom_boundary_cells \
        */SAEDSHT05_ECAP_B_1 \
    -left_boundary_cell \
        */SAEDSHT05_ECAP_L \
    -right_boundary_cell \
        */SAEDSHT05_ECAP_R \
    -top_left_outside_corner_cell \
        */SAEDSHT05_ECAP_TLC \
    -top_right_outside_corner_cell \
        */SAEDSHT05_ECAP_TRC \
    -bottom_left_outside_corner_cell \
        */SAEDSHT05_ECAP_BLC \
    -bottom_right_outside_corner_cell \
        */SAEDSHT05_ECAP_BRC \
    -top_left_inside_corner_cell \
        */SAEDSHT05_ECAP_TLC \
    -top_right_inside_corner_cell \
        */SAEDSHT05_ECAP_TRC \
    -bottom_left_inside_corner_cell \
        */SAEDSHT05_ECAP_BLC \
    -bottom_right_inside_corner_cell \
        */SAEDSHT05_ECAP_BRC


compile_boundary_cells


set ECAP_CELLS \
    [get_cells -quiet -hierarchical \
        -filter {ref_name =~ *ECAP*}]


puts ""
puts "INFO: ECAP cells = [sizeof_collection $ECAP_CELLS]"


##########################################################################################
# 27. INSERT TAP CELLS
#
# TAP cells periodically connect the semiconductor wells/substrate to the
# appropriate supply.
#
# They are required for a physically valid standard-cell implementation and
# help control well/substrate potential.
#
# SAED05 TAP cell:
#
#       SAEDSHT05_TAP
#
# Maximum spacing:
#
#       SAED05_TAP_MAX_SPACING_UM
#
# -pattern every_row
#
# distributes TAPs across all standard-cell rows.
#
# -skip_fixed_cells
#
# is especially important because the SRAM macros were fixed during
# floorplanning. ICC2 can therefore avoid placing TAP cells inside them.
#
# >>> STUDENTS: TECHNOLOGY REQUIREMENT — DO NOT MODIFY <<<
##########################################################################################

create_tap_cells \
    -lib_cell {*/SAEDSHT05_TAP} \
    -distance $SAED05_TAP_MAX_SPACING_UM \
    -pattern every_row \
    -skip_fixed_cells


set TAP_CELLS \
    [get_cells -quiet -hierarchical \
        -filter {ref_name =~ *TAP*}]


puts "INFO: TAP cells = [sizeof_collection $TAP_CELLS]"


##########################################################################################
# 28. CHECK TAP / SRAM OVERLAPS
#
# Even though create_tap_cells uses -skip_fixed_cells, explicitly verify that
# no TAP cell overlaps any SRAM.
#
# The script compares bounding boxes geometrically.
#
# For each TAP:
#
#       TAP rectangle
#
# is tested against:
#
#       every SRAM rectangle
#
# Two rectangles overlap if their projections overlap in BOTH X and Y.
#
# Any overlap:
#
#   - Is printed to the log.
#   - Increments TAP_SRAM_OVERLAPS.
#   - Causes the script to fail at the end of the check.
#
# EXPECTED:
#
#       TAP/SRAM overlaps = 0
#
# >>> STUDENTS: DO NOT REMOVE THIS SAFETY CHECK <<<
##########################################################################################

set TAP_SRAM_OVERLAPS 0


foreach_in_collection tap $TAP_CELLS {

    set tb \
        [get_attribute $tap bbox]

    if {$tb eq ""} {

        continue
    }


    set tll \
        [lindex $tb 0]

    set tur \
        [lindex $tb 1]


    set tx0 \
        [lindex $tll 0]

    set ty0 \
        [lindex $tll 1]

    set tx1 \
        [lindex $tur 0]

    set ty1 \
        [lindex $tur 1]


    foreach_in_collection mem $SRAM_MACROS {

        set mb \
            [get_attribute $mem bbox]

        set mll \
            [lindex $mb 0]

        set mur \
            [lindex $mb 1]


        set mx0 \
            [lindex $mll 0]

        set my0 \
            [lindex $mll 1]

        set mx1 \
            [lindex $mur 0]

        set my1 \
            [lindex $mur 1]


        if {
            ($tx1 > $mx0) &&
            ($tx0 < $mx1) &&
            ($ty1 > $my0) &&
            ($ty0 < $my1)
        } {

            incr TAP_SRAM_OVERLAPS


            puts "ERROR: TAP/SRAM overlap:"
            puts "       TAP  = [get_object_name $tap]"
            puts "       SRAM = [get_object_name $mem]"
        }
    }
}


puts "INFO: TAP/SRAM overlaps = $TAP_SRAM_OVERLAPS"


if {$TAP_SRAM_OVERLAPS != 0} {

    error "TAP/SRAM overlaps detected"
}


##########################################################################################
# 29. FINAL PG CONNECTIONS INCLUDING BODY BIAS
#
# Perform a final logical connection of standard VDD/VSS pins, followed by the
# SAED05 well/body-bias connections.
#
# Normal power:
#
#       VDD pins -> VDD
#       VSS pins -> VSS
#
# Body bias:
#
#       VBP -> VDD
#       VBN -> VSS
#
# The body-bias connections are conditional because the corresponding port
# variables or pins may not be present in every loaded library object.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

connect_pg_net \
    -net $NDM_POWER_NET \
    [get_pins -quiet -hierarchical "*/$NDM_POWER_PORT"]


connect_pg_net \
    -net $NDM_GROUND_NET \
    [get_pins -quiet -hierarchical "*/$NDM_GROUND_PORT"]


##########################################################################################
# VBP -> VDD
#
# VBP represents the N-well / PMOS body-bias connection in this SAED05 setup.
#
# When present, connect it to VDD.
##########################################################################################

if {[info exists NDM_NWELL_BIAS_PORT]} {

    set VBP_PINS \
        [get_pins -quiet -hierarchical \
            "*/$NDM_NWELL_BIAS_PORT"]


    if {[sizeof_collection $VBP_PINS] > 0} {

        connect_pg_net \
            -net $NDM_POWER_NET \
            $VBP_PINS
    }
}


##########################################################################################
# VBN -> VSS
#
# VBN represents the P-well / NMOS body-bias connection in this SAED05 setup.
#
# When present, connect it to VSS.
##########################################################################################

if {[info exists NDM_PWELL_BIAS_PORT]} {

    set VBN_PINS \
        [get_pins -quiet -hierarchical \
            "*/$NDM_PWELL_BIAS_PORT"]


    if {[sizeof_collection $VBN_PINS] > 0} {

        connect_pg_net \
            -net $NDM_GROUND_NET \
            $VBN_PINS
    }
}


##########################################################################################
# 30. FINAL PG SHAPE COUNTS
#
# Print the number of VDD/VSS physical shapes present on the important PG
# layers:
#
#       MEI
#       ME1
#       ME9
#       ME10
#       Global mesh layers
#       Global ring layers
#
# This is primarily a diagnostic summary.
#
# It makes major PG-generation failures visible directly in the ICC2 log.
##########################################################################################

puts ""
puts "======================================================================"
puts " FINAL PG SHAPE COUNTS"
puts "======================================================================"


foreach net [list \
    $NDM_POWER_NET \
    $NDM_GROUND_NET \
] {

    foreach layer [list \
        MEI \
        ME1 \
        ME9 \
        ME10 \
        $PG_MESH_H_LAYER \
        $PG_MESH_V_LAYER \
        $PG_RING_H_LAYER \
        $PG_RING_V_LAYER \
    ] {

        set s \
            [get_shapes \
                -quiet \
                -of_objects [get_nets $net] \
                -filter "layer.name == $layer"]


        puts "$net $layer count = [sizeof_collection $s]"
    }
}


##########################################################################################
# 31. PG CONNECTIVITY
#
# check_pg_connectivity examines whether standard-cell and macro PG pins are
# connected to the intended power network.
#
# IMPORTANT INTERPRETATION
# ------------------------
#
# Do not automatically declare the entire power plan invalid merely because
# this command reports isolated empty wire fragments.
#
# The critical functional requirements are:
#
#       floating hard macros   = 0
#       standard-cell PG pins  = connected
#
# Actual electrical open-net verification is performed separately later with:
#
#       check_routes
#
# STUDENTS:
#
# Read the report carefully rather than treating every diagnostic message as
# equivalent.
##########################################################################################

puts ""
puts "======================================================================"
puts " PG CONNECTIVITY"
puts "======================================================================"


check_pg_connectivity \
    -nets [get_nets [list \
        $NDM_POWER_NET \
        $NDM_GROUND_NET \
    ]] \
    -check_std_cell_pins all \
    -check_macro_pins all


##########################################################################################
# 32. PG DRC
#
# Run physical design-rule checks on the power network.
#
# IMPORTANT:
#
# At this stage filler cells have NOT yet been inserted and create_cut_metals
# has NOT yet been executed.
#
# Therefore some ECAP/MEI frame-related artifacts can still appear.
#
# The final design will undergo additional cleanup/checking later in the flow.
##########################################################################################

puts ""
puts "======================================================================"
puts " PG DRC"
puts "======================================================================"


check_pg_drc


##########################################################################################
# 33. STRICT MISSING-VIA DIAGNOSTIC
#
# This first missing-via check is intentionally STRICT and is retained for
# diagnostic information.
#
# In the validated implementation it reported:
#
#       VDD : 4 x VI9
#       VSS : 1 x VI9
#
# However, all five disappear when illegal tiny intersections are ignored.
#
# Therefore this strict report should be interpreted together with the
# functional check in the next section.
##########################################################################################

puts ""
puts "======================================================================"
puts " STRICT PG MISSING-VIA DIAGNOSTIC"
puts "======================================================================"


check_pg_missing_vias \
    -nets [get_nets [list \
        $NDM_POWER_NET \
        $NDM_GROUND_NET \
    ]] \
    -output_file pg_missing_vias_strict.rpt


##########################################################################################
# 34. FUNCTIONAL MISSING-VIA CHECK
#
# Some metal shapes may geometrically touch over an extremely small region
# that cannot physically fit a legal via.
#
# Those are not valid via sites.
#
# -ignore_small_intersections removes these impossible locations from the
# diagnostic.
#
# EXPECTED FOR THE VALIDATED BASELINE:
#
#       VDD missing vias = 0
#       VSS missing vias = 0
#
# This is the missing-via result that should be used to judge the functional
# PG connectivity of the design.
##########################################################################################

puts ""
puts "======================================================================"
puts " PG MISSING-VIA CHECK -- IGNORE ILLEGAL SMALL INTERSECTIONS"
puts "======================================================================"


check_pg_missing_vias \
    -nets [get_nets [list \
        $NDM_POWER_NET \
        $NDM_GROUND_NET \
    ]] \
    -ignore_small_intersections


##########################################################################################
# 35. ACTUAL PG OPEN-NET CHECK
#
# A missing-via diagnostic and an actual electrical open are not the same
# thing.
#
# check_routes explicitly extracts the VDD and VSS routing networks and checks
# for real open nets.
#
# This is therefore an important final electrical-connectivity verification.
#
# EXPECTED:
#
#       Total number of open nets = 0
#
# The check is run independently for VDD and VSS.
#
# >>> STUDENTS: THIS IS ONE OF THE MOST IMPORTANT END-OF-STAGE CHECKS <<<
##########################################################################################

puts ""
puts "======================================================================"
puts " VDD OPEN-NET CHECK"
puts "======================================================================"


check_routes \
    -nets [get_nets $NDM_POWER_NET] \
    -open_net true \
    -report_all_open_nets true


puts ""
puts "======================================================================"
puts " VSS OPEN-NET CHECK"
puts "======================================================================"


check_routes \
    -nets [get_nets $NDM_GROUND_NET] \
    -open_net true \
    -report_all_open_nets true


##########################################################################################
# 36. POWER-PLAN SUMMARY
#
# Print the key characteristics and physical-cell counts of the completed
# power plan.
#
# At this point the design should contain:
#
#   STANDARD-CELL POWER
#
#       MEI rails
#           |
#       ME1 local straps
#           |
#       ME12/ME13 mesh
#           |
#       ME14/ME15 ring
#
#
#   SRAM POWER
#
#       ME8 hard-macro PG terminals
#           |
#       ME9 connection straps
#           |
#       ME9/ME10 SRAM rings
#           |
#       ME12/ME13 global mesh
#
#
#   PHYSICAL-ONLY CELLS
#
#       SAED05 ECAP boundary cells
#       SAED05 TAP cells
#
#
# The summary also repeats three critical flow rules that remain relevant
# during the later placement/CTS/finalization stages.
##########################################################################################

puts ""
puts "======================================================================"
puts " SAED05 POWER PLAN COMPLETE"
puts "======================================================================"

puts "Power net             : $NDM_POWER_NET"
puts "Ground net            : $NDM_GROUND_NET"

puts "Std-cell rails        : $PG_STD_CELL_LAYER"
puts "Local straps          : $PG_LOCAL_V_LAYER"

puts "Global mesh           : $PG_MESH_H_LAYER / $PG_MESH_V_LAYER"
puts "Global ring           : $PG_RING_H_LAYER / $PG_RING_V_LAYER"

puts "SRAM local PG         : ME8 -> ME9 -> ME9/ME10 ring"
puts "SRAM ME1 PG halo       : $SRAM_LOCAL_PG_HALO_UM um"

puts "SRAM macros           : [sizeof_collection $SRAM_MACROS]"
puts "ECAP cells            : [sizeof_collection $ECAP_CELLS]"
puts "TAP cells             : [sizeof_collection $TAP_CELLS]"
puts "TAP/SRAM overlaps     : $TAP_SRAM_OVERLAPS"

puts ""
puts "IMPORTANT:"
puts "  - Do NOT recompile S_top_mesh after placement."
puts "  - Do NOT force the 5 tiny VI9 intersections."
puts "  - Do NOT run create_cut_metals until after filler insertion."

puts "======================================================================"
puts ""
