##########################################################################################
# SAED05 OFFICIAL COLORED TRACK SETUP
#
# PURPOSE
# -------
# This script replaces ICC2's default routing tracks on the SAED05
# double-patterned lower metal layers with the official color-aware track
# structure required by the technology.
#
# The affected layers are:
#
#       MEI
#       ME1
#       ME2
#       ME3
#       ME4
#       ME5
#
# These track definitions determine:
#
#   - Routing-grid locations
#   - Preferred routing orientation
#   - Mask/color assignment
#   - Track spacing
#   - Layer-specific offsets
#
# IMPORTANT:
#
# These values are TECHNOLOGY DATA, not design-space exploration parameters.
#
# >>> STUDENTS: DO NOT MODIFY THIS FILE <<<
#
# Changing these values can make the physical-design flow inconsistent with
# the SAED05 routing and double-patterning rules.
##########################################################################################


##########################################################################################
# READ TECHNOLOGY PITCH VALUES
#
# The routing pitch of each layer is obtained directly from the SAED05
# technology database already loaded in ICC2.
#
# Pitch is the nominal distance between adjacent routing tracks.
#
# These values are later used to construct alternating mask-one / mask-two
# tracks on ME1-ME5.
#
# MEI_p is also read here for completeness, although MEI uses a special
# nonuniform track structure defined explicitly below.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

set MEI_p [get_attribute [get_layers MEI] pitch]
set ME1_p [get_attribute [get_layers ME1] pitch]
set ME2_p [get_attribute [get_layers ME2] pitch]
set ME3_p [get_attribute [get_layers ME3] pitch]
set ME4_p [get_attribute [get_layers ME4] pitch]
set ME5_p [get_attribute [get_layers ME5] pitch]


##########################################################################################
# REMOVE DEFAULT TRACKS ON ALL DOUBLE-PATTERNED LAYERS
#
# ICC2 initially creates default routing tracks from the technology data.
#
# For the SAED05 colored-routing flow, those default tracks must first be
# removed so that the exact mask-aware track structure can be recreated.
#
# All six lower layers used by the double-patterning flow are cleared here.
#
# >>> STUDENTS: DO NOT REMOVE OR REORDER THESE COMMANDS <<<
##########################################################################################

remove_tracks -layer MEI
remove_tracks -layer ME1
remove_tracks -layer ME2
remove_tracks -layer ME3
remove_tracks -layer ME4
remove_tracks -layer ME5


##########################################################################################
# MEI
#
# MEI uses a SPECIAL NONUNIFORM HORIZONTAL COLORED TRACK STRUCTURE.
#
# Unlike ME1-ME5, its tracks are not generated simply by alternating masks at
# one technology pitch.
#
# Six interleaved track families are created inside every 0.168 um interval.
#
# Their offsets are:
#
#       0.000 um   mask_one
#       0.030 um   mask_two
#       0.057 um   mask_one
#       0.084 um   mask_two
#       0.111 um   mask_one
#       0.138 um   mask_two
#
# The masks therefore alternate:
#
#       mask_one -> mask_two -> mask_one -> mask_two -> ...
#
# create_track uses:
#
#   -dir Y
#
# because the track coordinate changes in Y, producing horizontal routing
# tracks.
#
# The end-grid parameters reproduce the exact SAED05 reference-grid behavior
# near the edges of the core area.
#
# >>> STUDENTS: THESE NUMBERS ARE TECHNOLOGY-SPECIFIC. DO NOT MODIFY <<<
##########################################################################################

create_track \
    -layer MEI \
    -dir Y \
    -relative_to core \
    -mask_pattern {mask_one} \
    -offset 0.000 \
    -space 0.168 \
    -end_grid_high_steps 0.012 \
    -end_grid_low_steps 0.012 \
    -end_grid_high_offset 0.006 \
    -end_grid_low_offset 0.006 \
    -end_grid_relative_to core_area

create_track \
    -layer MEI \
    -dir Y \
    -relative_to core \
    -mask_pattern {mask_two} \
    -offset 0.030 \
    -space 0.168 \
    -end_grid_high_steps 0.012 \
    -end_grid_low_steps 0.012 \
    -end_grid_high_offset 0.006 \
    -end_grid_low_offset 0.006 \
    -end_grid_relative_to core_area

create_track \
    -layer MEI \
    -dir Y \
    -relative_to core \
    -mask_pattern {mask_one} \
    -offset 0.057 \
    -space 0.168 \
    -end_grid_high_steps 0.012 \
    -end_grid_low_steps 0.012 \
    -end_grid_high_offset 0.006 \
    -end_grid_low_offset 0.006 \
    -end_grid_relative_to core_area

create_track \
    -layer MEI \
    -dir Y \
    -relative_to core \
    -mask_pattern {mask_two} \
    -offset 0.084 \
    -space 0.168 \
    -end_grid_high_steps 0.012 \
    -end_grid_low_steps 0.012 \
    -end_grid_high_offset 0.006 \
    -end_grid_low_offset 0.006 \
    -end_grid_relative_to core_area

create_track \
    -layer MEI \
    -dir Y \
    -relative_to core \
    -mask_pattern {mask_one} \
    -offset 0.111 \
    -space 0.168 \
    -end_grid_high_steps 0.012 \
    -end_grid_low_steps 0.012 \
    -end_grid_high_offset 0.006 \
    -end_grid_low_offset 0.006 \
    -end_grid_relative_to core_area

create_track \
    -layer MEI \
    -dir Y \
    -relative_to core \
    -mask_pattern {mask_two} \
    -offset 0.138 \
    -space 0.168 \
    -end_grid_high_steps 0.012 \
    -end_grid_low_steps 0.012 \
    -end_grid_high_offset 0.006 \
    -end_grid_low_offset 0.006 \
    -end_grid_relative_to core_area


##########################################################################################
# ME1 — VERTICAL
#
# ME1 is a preferred VERTICAL routing layer.
#
# In create_track:
#
#       -dir X
#
# means that track positions vary along the X-axis, producing vertical wires.
#
# Two interleaved track sets are created:
#
#       mask_one
#       mask_two
#
# Each individual color repeats every:
#
#       2 x ME1 pitch
#
# while mask_two is shifted by one ME1 pitch relative to mask_one.
#
# ME1 has an additional technology-specific +0.012 um offset:
#
#       First mask_one track = +0.012 um
#       First mask_two track = ME1 pitch + 0.012 um
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

create_track \
    -layer ME1 \
    -dir X \
    -mask_pattern mask_one \
    -space [expr {2.0 * $ME1_p}] \
    -offset 0.012 \
    -relative_to core

create_track \
    -layer ME1 \
    -dir X \
    -mask_pattern mask_two \
    -space [expr {2.0 * $ME1_p}] \
    -offset [expr {$ME1_p + 0.012}] \
    -relative_to core


##########################################################################################
# ME2 — HORIZONTAL
#
# ME2 is a preferred HORIZONTAL routing layer.
#
# Therefore:
#
#       -dir Y
#
# is used so track positions vary in Y.
#
# Double-patterning is represented by two alternating track sets:
#
#       mask_one starts at offset 0
#       mask_two starts one ME2 pitch later
#
# Each color repeats every two ME2 pitches.
#
# Conceptually:
#
#       mask_one | mask_two | mask_one | mask_two | ...
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

create_track \
    -layer ME2 \
    -dir Y \
    -mask_pattern mask_one \
    -space [expr {2.0 * $ME2_p}] \
    -offset 0 \
    -relative_to core

create_track \
    -layer ME2 \
    -dir Y \
    -mask_pattern mask_two \
    -space [expr {2.0 * $ME2_p}] \
    -offset $ME2_p \
    -relative_to core


##########################################################################################
# ME3 — VERTICAL
#
# ME3 returns to the preferred VERTICAL routing direction.
#
# As with ME1:
#
#       -dir X
#
# creates vertical routing tracks.
#
# mask_one begins at offset 0 and mask_two begins one ME3 pitch later.
#
# Each mask pattern repeats every two pitches.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

create_track \
    -layer ME3 \
    -dir X \
    -mask_pattern mask_one \
    -space [expr {2.0 * $ME3_p}] \
    -offset 0 \
    -relative_to core

create_track \
    -layer ME3 \
    -dir X \
    -mask_pattern mask_two \
    -space [expr {2.0 * $ME3_p}] \
    -offset $ME3_p \
    -relative_to core


##########################################################################################
# ME4 — HORIZONTAL
#
# ME4 uses the same alternating-mask principle as ME2.
#
#       mask_one : offset 0
#       mask_two : offset ME4 pitch
#
# Each mask repeats every two pitches.
#
# The preferred routing direction is horizontal.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

create_track \
    -layer ME4 \
    -dir Y \
    -mask_pattern mask_one \
    -space [expr {2.0 * $ME4_p}] \
    -offset 0 \
    -relative_to core

create_track \
    -layer ME4 \
    -dir Y \
    -mask_pattern mask_two \
    -space [expr {2.0 * $ME4_p}] \
    -offset $ME4_p \
    -relative_to core


##########################################################################################
# ME5 — VERTICAL
#
# ME5 is the final layer in this explicitly reconstructed colored-track set.
#
# It uses vertical preferred routing:
#
#       -dir X
#
# and the same alternating double-patterning structure:
#
#       mask_one : offset 0
#       mask_two : offset ME5 pitch
#
# Each color therefore repeats every two ME5 pitches.
#
# Layers above ME5 do not use this explicit colored-track construction in the
# provided project flow.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

create_track \
    -layer ME5 \
    -dir X \
    -mask_pattern mask_one \
    -space [expr {2.0 * $ME5_p}] \
    -offset 0 \
    -relative_to core

create_track \
    -layer ME5 \
    -dir X \
    -mask_pattern mask_two \
    -space [expr {2.0 * $ME5_p}] \
    -offset $ME5_p \
    -relative_to core


##########################################################################################
# END OF SAED05 COLORED TRACK SETUP
#
# After this script completes, ICC2 has the intended mask-aware routing grid
# for MEI through ME5.
#
# Subsequent placement, legalization, power planning, and routing stages rely
# on these tracks remaining unchanged.
##########################################################################################
