##########################################################################################
# PLACEMENT — DUAL-CORE CORTEX-M0 CMSDK + SAED05
#
# PURPOSE
# -------
# This script performs the FINAL standard-cell placement stage in ICC2.
#
# It is executed AFTER:
#
#   - SRAM macro placement and fixing
#   - Power-grid creation
#   - Boundary-cell insertion
#   - TAP-cell insertion
#
# At this point, the hard macros and major prerouted PG structures already
# exist. The task of placement is therefore to arrange the MOVABLE functional
# standard cells while respecting:
#
#   - Fixed SRAM macros
#   - Existing PG structures
#   - SAED05 colored-routing constraints
#   - Boundary and TAP cells
#   - Timing requirements
#
# The SAED05-specific legalizer settings are intentionally reasserted in this
# script even though they were configured earlier.
#
# This makes the placement stage self-contained and ensures that place_opt and
# legalize_placement use the required technology-aware behavior.
#
# STUDENTS:
#
# Most of this file is validated flow infrastructure and should remain
# unchanged.
#
# The optimization behavior of place_opt is the main placement operation;
# do not alter the technology-specific legalization or preroute rules.
##########################################################################################


##########################################################################################
# RESERVE TOP / BOTTOM EDGE ROWS
#
# SAED05 PG_MEI intentionally excludes the top and bottom block edges because
# of the boundary-cell architecture.
#
# Movable functional standard cells must therefore NOT occupy those edge rows.
#
# The code below:
#
#   1. Reads the standard-cell site height.
#   2. Reads the core bounding box.
#   3. Constructs one-row-high regions at the bottom and top edges.
#   4. Creates HARD placement blockages over those regions.
#
# These blockages prevent place_opt from using areas that are intentionally
# outside the MEI standard-cell PG region.
#
# >>> STUDENTS: DO NOT REMOVE THESE BLOCKAGES <<<
##########################################################################################

set site_H [get_attribute [get_site_defs unit] height]

set core_bbox [get_attribute [get_core_area] bbox]
set core_ll   [lindex $core_bbox 0]
set core_ur   [lindex $core_bbox 1]

set core_xmin [lindex $core_ll 0]
set core_ymin [lindex $core_ll 1]
set core_xmax [lindex $core_ur 0]
set core_ymax [lindex $core_ur 1]

set bottom_row_top [expr {$core_ymin + $site_H}]
set top_row_bot    [expr {$core_ymax - $site_H}]

puts "Core bbox     = $core_bbox"
puts "Site height   = $site_H"

puts "Bottom blocked row = \
{{${core_xmin} ${core_ymin}} {${core_xmax} ${bottom_row_top}}}"

puts "Top blocked row = \
{{${core_xmin} ${top_row_bot}} {${core_xmax} ${core_ymax}}}"

create_placement_blockage \
    -name BLOCK_BOTTOM_EDGE_ROW \
    -type hard \
    -purpose user \
    -boundary [list \
        [list $core_xmin $core_ymin] \
        [list $core_xmax $bottom_row_top]]

create_placement_blockage \
    -name BLOCK_TOP_EDGE_ROW \
    -type hard \
    -purpose user \
    -boundary [list \
        [list $core_xmin $top_row_bot] \
        [list $core_xmax $core_ymax]]


##########################################################################################
# PLACEMENT OPTIMIZATION SETUP
#
# Configure timing and optimization behavior before place_opt.
#
# These settings ensure that ICC2 considers:
#
#   - Recovery/removal timing checks
#   - Timing case analysis
#   - The fact that this project has no scan DEF
#
# Inserted optimization instances receive the prefix:
#
#       place_
#
# This makes cells introduced during placement optimization easier to identify
# later in the design.
##########################################################################################

# Enable recovery/removal timing checks.
set_app_options \
    -name time.disable_recovery_removal_checks \
    -value false

# Enable timing case analysis.
set_app_options \
    -name time.disable_case_analysis \
    -value false

# No scan DEF is provided for this design.
set_app_options \
    -name place.coarse.continue_on_missing_scandef \
    -value true

# Prefix instances inserted by placement optimization.
set_app_options \
    -name opt.common.user_instance_name_prefix \
    -value place_


# -----------------------------------------------------------------------------
# OPTIMIZACION DE POTENCIA
#
# La potencia total esta en el limite (15.024 mW a 3.84 ns). El 86 % es de
# las SRAM y no se puede reducir; se activa la optimizacion de potencia
# dinamica + leakage para recortar la parte de la logica (~2 mW) y asi poder
# bajar el periodo sin pasar de 15 mW.
#
# func_tt es el escenario que usa report_power.
# -----------------------------------------------------------------------------

set_scenario_status func_tt \
    -dynamic_power true \
    -leakage_power true

set_app_options \
    -name opt.power.mode \
    -value total

set_app_options \
    -name opt.power.effort \
    -value high

##########################################################################################
# SAED05 LEGALIZER SETTINGS
#
# These options make placement/legalization compatible with:
#
#   - Existing prerouted PG geometry
#   - Colored lower-metal layers
#   - SAED05 physical-cell variants
#
# Although similar options were configured earlier in floorplanning and in
# saed05_placement_rules.tcl, they are deliberately reasserted here so the
# placement stage remains robust when executed from a checkpoint or separate
# session.
#
# >>> STUDENTS: TECHNOLOGY-SPECIFIC — DO NOT MODIFY <<<
##########################################################################################

set_app_options \
    -name place.legalize.enable_advanced_legalizer \
    -value true

set_app_options \
    -name place.legalize.enable_advanced_prerouted_net_check \
    -value true

set_app_options \
    -name place.legalize.enable_prerouted_net_check \
    -value true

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


##########################################################################################
# SAED05 LEGALIZER PREROUTE KEEPOUTS
#
# These keepouts prevent standard-cell pins from being legalized too close to
# existing ME1 power-grid geometry.
#
# Two kinds of protection are used:
#
#   1. ME1 STRAP keepout for selected FSD / CKG library-cell families.
#
#   2. ME1 VIA keepout for all library pins.
#
# These are the same types of preroute protections used by the validated
# SAED05 placement flow.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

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
# PRE-PLACEMENT CHECKS
#
# Before place_opt starts, verify that the physical-design state is the one
# expected by this stage.
#
# In particular:
#
#   - Exactly SRAM_MACRO_COUNT hard SRAM macros must exist.
#   - Those SRAM macros must still be fixed.
#   - TAP and boundary cells should already be present.
#
# If these assumptions are violated, placement should not continue.
##########################################################################################

puts ""
puts "============================================================"
puts " STARTING SAED05 PLACEMENT"
puts "============================================================"


set SRAM_MACROS \
    [get_cells -hierarchical -filter "ref_name == $SRAM_MACRO_REF"]

set SRAM_COUNT \
    [sizeof_collection $SRAM_MACROS]


puts "INFO: SRAM macros before placement = $SRAM_COUNT"


if {$SRAM_COUNT != $SRAM_MACRO_COUNT} {
    error "Expected $SRAM_MACRO_COUNT SRAM macros, found $SRAM_COUNT"
}


##########################################################################################
# VERIFY SRAM MACROS REMAIN FIXED
#
# The SRAM positions were established during floorplanning and must not move
# after their local PG structures and surrounding design geometry have been
# created.
#
# If any SRAM has lost its fixed status, stop immediately.
##########################################################################################

foreach_in_collection m $SRAM_MACROS {

    if {![get_attribute $m is_fixed]} {
        error "SRAM macro is not fixed: [get_object_name $m]"
    }
}


puts "INFO: All SRAM macros are fixed"


##########################################################################################
# CHECK PHYSICAL-CELL POPULATION
#
# Boundary cells and TAP cells were inserted during power planning.
#
# Their counts are printed here as a basic sanity check before place_opt.
#
# The script does not require a specific count because the exact number
# depends on floorplan geometry and TAP spacing.
##########################################################################################

set TAP_CELLS \
    [get_cells -quiet -hierarchical -filter {ref_name =~ *TAP*}]

set ECAP_CELLS \
    [get_cells -quiet -hierarchical -filter {ref_name =~ *ECAP*}]


puts "INFO: TAP cells before placement  = [sizeof_collection $TAP_CELLS]"
puts "INFO: ECAP cells before placement = [sizeof_collection $ECAP_CELLS]"


##########################################################################################
# CELL COUNT BEFORE PLACE_OPT
#
# Record the total cell count before placement optimization.
#
# place_opt may insert or modify cells to improve implementation quality.
#
# Comparing the before/after cell count provides a simple indication of how
# much optimization changed the synthesized implementation.
##########################################################################################

set PRE_PLACE_CELL_COUNT \
    [sizeof_collection [get_cells -hierarchical]]

puts "INFO: Total cells before place_opt = $PRE_PLACE_CELL_COUNT"


##########################################################################################
# PLACEMENT OPTIMIZATION
#
# place_opt is the main operation of this stage.
#
# At this point:
#
#   - SRAM macros are fixed.
#   - PG preroutes already exist.
#   - Boundary cells already exist.
#   - TAP cells already exist.
#
# Therefore place_opt operates mainly on the movable functional standard cells
# while respecting:
#
#   - Timing constraints
#   - Fixed objects
#   - Placement blockages
#   - Existing power-grid geometry
#   - SAED05 color / legalization requirements
#
# place_opt may also insert buffers, inverters, or other optimization cells.
#
# This is the point where the design transitions from a preliminary floorplan
# arrangement to the final optimized standard-cell placement used for CTS.
##########################################################################################

puts ""
puts "INFO: Running place_opt..."
puts ""

place_opt


##########################################################################################
# RECONNECT PG NETS AFTER PLACE_OPT
#
# place_opt may insert new optimization cells.
#
# Those newly created cells also need their:
#
#       VDD
#       VSS
#
# pins connected to the corresponding logical PG nets.
#
# Reconnecting PG here ensures that the newly inserted population is included.
##########################################################################################

connect_pg_net \
    -net $NDM_POWER_NET \
    [get_pins -hierarchical "*/$NDM_POWER_PORT"]

connect_pg_net \
    -net $NDM_GROUND_NET \
    [get_pins -hierarchical "*/$NDM_GROUND_PORT"]


##########################################################################################
# SAED05 BODY-BIAS CONNECTIONS AFTER PLACE_OPT
#
# SAED05 standard cells may also expose body-bias pins:
#
#       VBP -> VDD
#       VBN -> VSS
#
# Because place_opt may have inserted additional cells, query the complete
# design again and connect any matching pins.
##########################################################################################

# SAED05 bias pins.
set VBP_PINS \
    [get_pins -quiet -hierarchical "*/$NDM_NWELL_BIAS_PORT"]

if {[sizeof_collection $VBP_PINS] > 0} {

    connect_pg_net \
        -net $NDM_POWER_NET \
        $VBP_PINS
}


set VBN_PINS \
    [get_pins -quiet -hierarchical "*/$NDM_PWELL_BIAS_PORT"]

if {[sizeof_collection $VBN_PINS] > 0} {

    connect_pg_net \
        -net $NDM_GROUND_NET \
        $VBN_PINS
}


##########################################################################################
# FINAL SAED05 LEGALIZATION
#
# Even after place_opt completes, explicitly run legalize_placement.
#
# This final pass checks the resulting cell locations against:
#
#   - MEI / ME1 PG preroutes
#   - Colored pin alignment
#   - FA / FB physical-cell variants
#   - Absolute spacing rules
#
# In other words:
#
#       place_opt
#
# determines an optimized placement, while:
#
#       legalize_placement
#
# ensures the final physical positions satisfy the detailed legality rules.
##########################################################################################

puts ""
puts "INFO: Running final SAED05 legalization..."
puts ""

legalize_placement


##########################################################################################
# RECONNECT PG AGAIN AFTER LEGALIZATION
#
# Variant-aware legalization may alter the physical implementation selected
# for some standard cells.
#
# Reconnect the complete VDD/VSS and body-bias pin population after this final
# legalization pass so PG connectivity reflects the final placed cell set.
##########################################################################################

connect_pg_net \
    -net $NDM_POWER_NET \
    [get_pins -hierarchical "*/$NDM_POWER_PORT"]

connect_pg_net \
    -net $NDM_GROUND_NET \
    [get_pins -hierarchical "*/$NDM_GROUND_PORT"]


set VBP_PINS \
    [get_pins -quiet -hierarchical "*/$NDM_NWELL_BIAS_PORT"]

if {[sizeof_collection $VBP_PINS] > 0} {

    connect_pg_net \
        -net $NDM_POWER_NET \
        $VBP_PINS
}


set VBN_PINS \
    [get_pins -quiet -hierarchical "*/$NDM_PWELL_BIAS_PORT"]

if {[sizeof_collection $VBN_PINS] > 0} {

    connect_pg_net \
        -net $NDM_GROUND_NET \
        $VBN_PINS
}


##########################################################################################
# VERIFY SRAM MACROS WERE NOT MOVED
#
# Re-query the SRAM macros after placement and confirm that every one remains
# fixed.
#
# Losing fixed status here would be a serious flow error because their PG
# structures and surrounding physical organization depend on their established
# floorplan locations.
##########################################################################################

set SRAM_MACROS \
    [get_cells -hierarchical -filter "ref_name == $SRAM_MACRO_REF"]


foreach_in_collection m $SRAM_MACROS {

    if {![get_attribute $m is_fixed]} {
        error "SRAM macro lost fixed status during placement: [get_object_name $m]"
    }
}


##########################################################################################
# CELL COUNT AFTER PLACE_OPT
#
# Count the resulting cells and compare against the pre-place_opt population.
#
# The reported value:
#
#       INSERTED_CELL_COUNT
#
# is actually the NET CHANGE in cell count:
#
#       post-placement count - pre-placement count
#
# It therefore reflects the combined effect of any insertions/removals made by
# placement optimization.
#
# It should not necessarily be interpreted as "number of buffers inserted."
##########################################################################################

set POST_PLACE_CELL_COUNT \
    [sizeof_collection [get_cells -hierarchical]]

set INSERTED_CELL_COUNT \
    [expr {$POST_PLACE_CELL_COUNT - $PRE_PLACE_CELL_COUNT}]


puts ""
puts "INFO: Total cells before place_opt = $PRE_PLACE_CELL_COUNT"
puts "INFO: Total cells after place_opt  = $POST_PLACE_CELL_COUNT"
puts "INFO: Net change in cell count     = $INSERTED_CELL_COUNT"


##########################################################################################
# PLACEMENT LEGALITY
#
# Verify that the final placement is physically legal.
#
# check_legality -verbose can identify issues such as:
#
#   - Cell overlaps
#   - Illegal row locations
#   - Site-alignment problems
#   - Placement-rule violations
#
# STUDENTS:
#
# This is one of the main end-of-placement checks. Review the log rather than
# simply assuming that place_opt completed successfully.
##########################################################################################

puts ""
puts "============================================================"
puts " PLACEMENT LEGALITY"
puts "============================================================"

check_legality -verbose


##########################################################################################
# PG DRC AFTER FINAL LEGALIZATION
#
# Re-check the power-grid design rules after the standard-cell population has
# been optimized and legalized around the prerouted PG structures.
#
# Before placement, the design had 88 MEI shorts.
#
# This checkpoint is therefore important for determining whether the
# preroute-aware legalization behavior successfully resolved those conflicts.
#
# STUDENTS:
#
# Compare this result with the PG state before placement.
##########################################################################################

puts ""
puts "============================================================"
puts " PG DRC AFTER PLACEMENT"
puts "============================================================"

check_pg_drc


##########################################################################################
# PG CONNECTIVITY AFTER FINAL PLACEMENT
#
# Verify that the final placed standard-cell and SRAM populations remain
# connected to both power rails.
#
# Desired result:
#
#   VDD:
#
#       floating std cells   = 0
#       floating hard macros = 0
#
#   VSS:
#
#       floating std cells   = 0
#       floating hard macros = 0
#
# Any floating functional cell or SRAM would indicate a real power-delivery
# problem that must be resolved before proceeding.
##########################################################################################

puts ""
puts "============================================================"
puts " PG CONNECTIVITY AFTER PLACEMENT"
puts "============================================================"

check_pg_connectivity \
    -nets [get_nets [list \
        $NDM_POWER_NET \
        $NDM_GROUND_NET \
    ]] \
    -check_std_cell_pins all \
    -check_macro_pins all


##########################################################################################
# MISSING PG VIA CHECK
#
# Check for PG intersections that appear to require vias but do not contain
# them.
#
# Recall from powerplan.tcl that very small geometric intersections can
# sometimes be reported by strict missing-via diagnostics even though a legal
# via cannot physically fit.
#
# Interpret this result together with the validated PG checks from the power
# planning stage.
##########################################################################################

check_pg_missing_vias


##########################################################################################
# PLACEMENT QUALITY OF RESULTS
#
# report_qor summarizes implementation quality after placement.
#
# Depending on the active ICC2 setup, the report typically includes useful
# information related to:
#
#   - Timing
#   - Area
#   - Design-rule status
#   - Optimization statistics
#
# This is one of the key reports students should use when evaluating the
# physical consequences of the placement stage.
##########################################################################################

puts ""
puts "============================================================"
puts " PLACEMENT QoR"
puts "============================================================"

report_qor


##########################################################################################
# PLACEMENT SUMMARY
#
# Print a compact end-of-stage summary containing:
#
#   - Number of SRAM macros
#   - Number of TAP cells
#   - Number of boundary cells
#   - Cell count before place_opt
#   - Cell count after place_opt
#   - Net change in cell count
#
# At this point:
#
#   - SRAM macros remain fixed.
#   - Functional standard cells have been optimized and legalized.
#   - PG connectivity has been refreshed.
#   - Placement legality has been checked.
#
# The design is now ready for the clock-tree-synthesis stage.
##########################################################################################

puts ""
puts "============================================================"
puts " SAED05 PLACEMENT COMPLETE"
puts "============================================================"
puts "SRAM macros           : [sizeof_collection $SRAM_MACROS]"
puts "TAP cells             : [sizeof_collection $TAP_CELLS]"
puts "ECAP cells            : [sizeof_collection $ECAP_CELLS]"
puts "Cells before place_opt: $PRE_PLACE_CELL_COUNT"
puts "Cells after place_opt : $POST_PLACE_CELL_COUNT"
puts "Net cell-count change : $INSERTED_CELL_COUNT"
puts "============================================================"
puts ""
