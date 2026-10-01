##########################################################################################
# SAED05 PREROUTE-AWARE PLACEMENT / LEGALIZATION RULES
#
# PURPOSE
# -------
# This file configures ICC2 so that standard-cell placement and legalization
# correctly account for the SAED05-specific prerouted power structures and
# lower-metal coloring constraints.
#
# SOURCE ORDER
# ------------
#
# Source this file:
#
#       AFTER powerplan.tcl
#       BEFORE placement / place_opt
#
# Keep these settings active through CTS / clock_opt.
#
# If placement or CTS is started from a separate ICC2 checkpoint or session,
# source this file again before any optimization or legalization step.
#
#
# WHY THIS FILE IS IMPORTANT
# --------------------------
#
# After power planning, the design already contains prerouted PG structures,
# including:
#
#       MEI rails
#       ME1 local PG straps
#       stacked PG-via landing geometry
#
# Standard cells must therefore be legalized not only with respect to normal
# cell-to-cell spacing, but also with respect to those existing PG shapes.
#
# In addition, SAED05 uses colored lower metal layers, so cell placement must
# remain compatible with pin-color alignment rules.
#
#
# STUDENTS
# --------
#
# These settings are part of the validated SAED05 implementation flow.
#
# They are NOT placement optimization knobs.
#
# >>> DO NOT MODIFY THIS FILE FOR THE BASELINE FLOW <<<
##########################################################################################


##########################################################################################
# ADVANCED PREROUTE-AWARE LEGALIZATION
#
# Enable ICC2's advanced legalizer and force it to consider prerouted nets
# while moving cells into legal locations.
#
# This is especially important after powerplan.tcl because MEI / ME1 PG
# geometry already exists before standard-cell placement.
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


##########################################################################################
# PIN-COLOR-AWARE LEGALIZATION
#
# SAED05 uses color-aware / double-patterned routing on its lower metal layers.
#
# Cell positions therefore cannot be selected independently from the routing
# grid because moving a cell can change how its pins align with the available
# colored tracks.
#
# ICC2 is instructed to check pin-color alignment on:
#
#       MEI
#       ME1
#       ME2
#       ME3
#
# These are technology-specific settings.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

set_app_options \
    -name place.legalize.enable_pin_color_alignment_check \
    -value true

set_app_options \
    -name place.legalize.pin_color_alignment_layers \
    -value {MEI ME1 ME2 ME3}


##########################################################################################
# ADDITIONAL SAED05 LEGALIZATION RULES
#
# enable_absolute_distance_spacing_rule
#
#   Enables additional distance-based spacing checks required by the
#   technology-aware legalizer.
#
#
# pin_color_alignment_width_threshold_on_layers
#
#   Applies the configured pin-color alignment behavior to the specified MEI
#   geometry.
#
#
# avoid_pins_under_preroute_layers
#
#   Prevents cell pins from being placed in problematic locations underneath
#   existing prerouted MEI / ME1 structures.
#
#
# enable_variant_aware
#
#   Allows legalization to account for physical cell variants while searching
#   for legal placements.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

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
# GLOBAL ME1 VIA KEEPOUT FOR ALL LIBRARY PINS
#
# CRITICAL RULE FOR THIS DESIGN
# -----------------------------
#
# During power planning, compile_pg for the upper ME12 / ME13 mesh creates
# stacked PG-via structures down toward the lower PG network.
#
# Their lowest landing geometry can appear on ME1.
#
# Standard-cell pins must not be legalized too close to these prerouted via
# structures.
#
# This rule therefore creates a small:
#
#       0.05 um x 0.05 um
#
# keepout around ME1 prerouted-via geometry for EVERY library pin.
#
# The purpose is not to reserve large placement regions. It provides a local
# clearance so the legalizer does not place cell pins directly against the
# existing PG-via landing structures.
#
# >>> STUDENTS: DO NOT REMOVE OR REDUCE THIS KEEPOUT <<<
##########################################################################################

set_legalizer_preroute_keepout \
    -layer ME1 \
    -type via \
    -keepout {0.05 0.05} \
    -lib_pins [get_lib_pins */*/*]


##########################################################################################
# SAED05 SPECIAL-CELL ME1 STRAP KEEPOUTS
#
# The SAED05 reference flow requires additional clearance between prerouted
# ME1 PG straps and selected special-cell families.
#
# The relevant library-cell families are:
#
#       *_FSD*
#       *_CKG*
#
# Rather than querying both families together, they are searched independently
# using -quiet.
#
# WHY?
#
# Some library configurations may contain one family but not the other.
#
# Using separate quiet queries prevents harmless missing-family cases from
# generating SEL-004 selection warnings.
#
# If the family exists, ICC2 applies:
#
#       Layer   = ME1
#       Type    = strap
#       Keepout = {0.1 0}
#
# These are SAED05 reference-flow rules rather than student design-space
# parameters.
##########################################################################################


##########################################################################################
# FSD FAMILY
#
# Find all library pins belonging to FSD-family cells.
#
# Apply the ME1 strap keepout only if matching pins exist.
##########################################################################################

set SAED05_FSD_PINS [get_lib_pins -quiet */*_FSD*/*]

if {[sizeof_collection $SAED05_FSD_PINS] > 0} {
    set_legalizer_preroute_keepout \
        -layer ME1 \
        -type strap \
        -keepout {0.1 0} \
        -lib_pins $SAED05_FSD_PINS
}


##########################################################################################
# CKG FAMILY
#
# Find all library pins belonging to CKG-family cells.
#
# CKG cells are associated with clock-gating structures in the SAED05
# library. Even though architectural clock-gating insertion is disabled in
# the course baseline, retaining the reference-flow rule makes this script
# robust to any matching cells present in the loaded design/library.
#
# Apply the ME1 strap keepout only when matching pins exist.
##########################################################################################

set SAED05_CKG_PINS [get_lib_pins -quiet */*_CKG*/*]

if {[sizeof_collection $SAED05_CKG_PINS] > 0} {
    set_legalizer_preroute_keepout \
        -layer ME1 \
        -type strap \
        -keepout {0.1 0} \
        -lib_pins $SAED05_CKG_PINS
}


##########################################################################################
# END OF SAED05 PLACEMENT RULES
#
# After this file is sourced, ICC2's legalizer is configured to account for:
#
#   - Existing prerouted PG geometry
#   - ME1 PG-via landing structures
#   - SAED05 lower-metal color alignment
#   - Special FSD / CKG strap-clearance rules
#
# These settings should remain active during:
#
#       placement
#       place_opt
#       CTS
#       clock_opt
#
# If a later stage starts from a newly opened checkpoint/session, source this
# file again before legalization or optimization.
##########################################################################################
