##########################################################################################
# COMMON TECHNOLOGY SETUP — SAED05
#
# PURPOSE
# -------
# This file defines the technology, timing libraries, physical libraries,
# parasitic models, routing-layer information, and power/ground names used
# throughout the project.
#
# It is shared by:
#   - Design Compiler (DC) for synthesis
#   - IC Compiler II (ICC2) for physical design
#
# >>> STUDENTS: READ THIS FILE, BUT DO NOT MODIFY IT <<<
#
# You are encouraged to read the definitions below to understand how the
# SAED05 technology is described to the EDA tools. However, the values in
# this file belong to the provided technology setup. Changing them may make
# the flow inconsistent or prevent the scripts from running correctly.
#
# IMPORTANT:
# This file contains primarily VARIABLE DEFINITIONS.
#
# ICC2 commands that operate on an existing physical-design database, such as:
#
#       set_app_options
#       set_ignored_layers
#       set_attribute [get_layers ...]
#       remove_tracks
#       create_track
#
# must be executed later, after the ICC2 design library/block has been created.
##########################################################################################


# Load the project-wide configuration.
#
# This file defines general project variables, including paths such as
# DESIGN_REF_PATH that are used below.
#
# STUDENTS: DO NOT CHANGE THIS LINE.

source "${WORK_DIR}/scripts/project_config.tcl"


##########################################################################################
# SAED05 EDK ROOT DIRECTORIES
#
# The SAED05 standard-cell library provides cells with different threshold
# voltages (Vt):
#
#   RVT : Regular-Vt
#   HVT : High-Vt
#   SHT : Super-High-Vt
#
# Different threshold-voltage options provide different speed/leakage
# tradeoffs. The synthesis and physical-design tools may select cells from
# these libraries during optimization.
#
# MEMIP contains the memory macros available in the technology.
#
# TECH_DATA contains the process technology information used by ICC2.
#
# STUDENTS: These paths are part of the provided technology setup.
#           DO NOT MODIFY.
##########################################################################################

set STD_RVT_ROOT  "${DESIGN_REF_PATH}/SAED05nm_EDK_STD_RVT"
set STD_HVT_ROOT  "${DESIGN_REF_PATH}/SAED05nm_EDK_STD_HVT"
set STD_SHT_ROOT  "${DESIGN_REF_PATH}/SAED05nm_EDK_STD_SHT"

set MEMIP_ROOT    "${DESIGN_REF_PATH}/SAED05nm_EDK_MEMIP"
set TECH_ROOT     "${DESIGN_REF_PATH}/SAED05nm_EDK_TECH_DATA"


##########################################################################################
# LIBRARY SEARCH PATHS
#
# These directories contain the compiled timing-library (.db) files.
#
# Synopsys tools use search paths to locate files referenced later in the
# flow.
#
# STUDENTS: DO NOT MODIFY.
##########################################################################################

set ADDITIONAL_SEARCH_PATH [list \
    "${STD_RVT_ROOT}/liberty/ccs/base" \
    "${STD_HVT_ROOT}/liberty/ccs/base" \
    "${STD_SHT_ROOT}/liberty/ccs/base" \
    "${MEMIP_ROOT}/liberty/ccs" \
]


##########################################################################################
# STANDARD-CELL AND MEMORY TIMING LIBRARIES
#
# A standard cell does not have one fixed delay. Its electrical behavior
# changes with:
#
#   P : manufacturing Process variation
#   V : supply Voltage
#   T : Temperature
#
# Together, these are commonly referred to as PVT conditions.
#
# This project provides three process corners:
#
#   TT : Typical transistors  @ 0.750 V, 25 C
#   SS : Slow transistors     @ 0.675 V, 25 C
#   FF : Fast transistors     @ 0.825 V, 25 C
#
# Each .db file contains timing and power models for one library at one
# operating corner.
#
# CCS timing models are used.
#
# STUDENTS: DO NOT MODIFY THESE FILE NAMES.
##########################################################################################


# -----------------------------------------------------------------------------
# TT CORNER — Typical process
#
# Voltage     : 0.750 V
# Temperature : 25 C
# -----------------------------------------------------------------------------

set RVT_TT_DB \
    "${STD_RVT_ROOT}/liberty/ccs/base/saed05rvt_base_ccs_tt0p75v25c.db"

set HVT_TT_DB \
    "${STD_HVT_ROOT}/liberty/ccs/base/saed05hvt_base_ccs_tt0p75v25c.db"

set SHT_TT_DB \
    "${STD_SHT_ROOT}/liberty/ccs/base/saed05sht_base_ccs_tt0p75v25c.db"

set MEMIP_TT_DB \
    "${MEMIP_ROOT}/liberty/ccs/saed05memip_tt0p75v25c.db"


# -----------------------------------------------------------------------------
# SS CORNER — Slow process
#
# Voltage     : 0.675 V
# Temperature : 25 C
# -----------------------------------------------------------------------------

set RVT_SS_DB \
    "${STD_RVT_ROOT}/liberty/ccs/base/saed05rvt_base_ccs_ss0p675v25c.db"

set HVT_SS_DB \
    "${STD_HVT_ROOT}/liberty/ccs/base/saed05hvt_base_ccs_ss0p675v25c.db"

set SHT_SS_DB \
    "${STD_SHT_ROOT}/liberty/ccs/base/saed05sht_base_ccs_ss0p675v25c.db"

set MEMIP_SS_DB \
    "${MEMIP_ROOT}/liberty/ccs/saed05memip_ss0p675v25c.db"


# -----------------------------------------------------------------------------
# FF CORNER — Fast process
#
# Voltage     : 0.825 V
# Temperature : 25 C
# -----------------------------------------------------------------------------

set RVT_FF_DB \
    "${STD_RVT_ROOT}/liberty/ccs/base/saed05rvt_base_ccs_ff0p825v25c.db"

set HVT_FF_DB \
    "${STD_HVT_ROOT}/liberty/ccs/base/saed05hvt_base_ccs_ff0p825v25c.db"

set SHT_FF_DB \
    "${STD_SHT_ROOT}/liberty/ccs/base/saed05sht_base_ccs_ff0p825v25c.db"

set MEMIP_FF_DB \
    "${MEMIP_ROOT}/liberty/ccs/saed05memip_ff0p825v25c.db"


##########################################################################################
# LIBRARY GROUPS
#
# The libraries above are grouped by PVT corner.
#
# Each corner includes:
#
#   - RVT standard cells
#   - HVT standard cells
#   - SHT standard cells
#   - Memory macros
#
# This makes it possible for other scripts to select one complete timing
# corner using a single variable.
#
# STUDENTS: DO NOT MODIFY.
##########################################################################################

set TT_LIBRARY_FILES [list \
    "${RVT_TT_DB}" \
    "${HVT_TT_DB}" \
    "${SHT_TT_DB}" \
    "${MEMIP_TT_DB}" \
]

set SS_LIBRARY_FILES [list \
    "${RVT_SS_DB}" \
    "${HVT_SS_DB}" \
    "${SHT_SS_DB}" \
    "${MEMIP_SS_DB}" \
]

set FF_LIBRARY_FILES [list \
    "${RVT_FF_DB}" \
    "${HVT_FF_DB}" \
    "${SHT_FF_DB}" \
    "${MEMIP_FF_DB}" \
]


# Complete list of all available timing views.
#
# IMPORTANT:
#
# ALL_LIBRARY_FILES is useful when another script needs to know every
# available timing library.
#
# However:
#
#   DO NOT use ALL_LIBRARY_FILES directly as the Design Compiler
#   target_library.
#
# TT, SS, and FF contain different timing models of the SAME logical cells.

set ALL_LIBRARY_FILES [concat \
    ${TT_LIBRARY_FILES} \
    ${SS_LIBRARY_FILES} \
    ${FF_LIBRARY_FILES} \
]


##########################################################################################
# ACTIVE DESIGN COMPILER SYNTHESIS CORNER
#
# Design Compiler performs synthesis using ONE timing corner at a time.
#
# The baseline project uses:
#
#       TT = Typical process conditions
#
# ACTIVE_CORNER determines which timing-library group becomes the
# target_library and link_library for synthesis.
#
# STUDENTS:
#
#   For the baseline flow, leave ACTIVE_CORNER at TT.
#
#   TT, SS, and FF are meaningful experimental choices and may be explored
#   later if explicitly requested by the project instructions.
#
#   DO NOT place TT, SS, and FF simultaneously in target_library.
#   They contain different timing views of the same logical cells.
##########################################################################################

if {![info exists ACTIVE_CORNER]} {
    set ACTIVE_CORNER "TT"
}

switch $ACTIVE_CORNER {

    "TT" {
        set TARGET_LIBRARY_FILES ${TT_LIBRARY_FILES}
        set LINK_LIBRARY_FILES   ${TT_LIBRARY_FILES}
    }

    "SS" {
        set TARGET_LIBRARY_FILES ${SS_LIBRARY_FILES}
        set LINK_LIBRARY_FILES   ${SS_LIBRARY_FILES}
    }

    "FF" {
        set TARGET_LIBRARY_FILES ${FF_LIBRARY_FILES}
        set LINK_LIBRARY_FILES   ${FF_LIBRARY_FILES}
    }

    default {
        error "Unknown ACTIVE_CORNER '$ACTIVE_CORNER'. Use TT, SS, or FF."
    }
}


##########################################################################################
# ICC2 NDM PHYSICAL REFERENCE LIBRARIES
#
# The .db files used above primarily provide logical, timing, and power
# information for synthesis.
#
# Physical design additionally requires information about the actual physical
# implementation of each cell: geometry, pins, routing access, etc.
#
# ICC2 accesses this information through NDM reference libraries.
#
# Unlike the PVT timing views above, the different Vt physical libraries
# represent different cells that ICC2 may use in the implementation.
# Therefore, all Vt physical libraries can be loaded together.
#
# The memory NDM contains the physical/timing views of the MEMIP macros.
#
# STUDENTS: DO NOT MODIFY.
##########################################################################################

set NDM_REFERENCE_LIB_DIRS [list \
    "${STD_RVT_ROOT}/ndm/saed05rvt_base_frame_timing_ccs.ndm" \
    "${STD_HVT_ROOT}/ndm/saed05hvt_base_frame_timing_ccs.ndm" \
    "${STD_SHT_ROOT}/ndm/saed05sht_base_frame_timing_ccs.ndm" \
    "${MEMIP_ROOT}/ndm/saed05memip_frame_timing_ccs.ndm" \
]


##########################################################################################
# TECHNOLOGY AND PARASITIC FILES
#
# These files describe the physical manufacturing technology and the
# resistance/capacitance behavior of interconnects.
#
# TECH_FILE
#   Describes the process technology used by the physical-design tool,
#   including routing layers, vias, and other physical information.
#
# MAP_FILE
#   Maps the layers in the technology file to the layers used by the
#   parasitic models.
#
# TLUPLUS_MAX_FILE
# TLUPLUS_MIN_FILE
# TLUPLUS_NOM_FILE
#   TLU+ models describe interconnect resistance and capacitance.
#   MAX, MIN, and NOM represent different RC conditions.
#
# GDS_MAP_FILE
#   Maps the internal SAED05 layer names to the GDSII layers used when the
#   final layout is exported.
#
# STUDENTS: DO NOT MODIFY.
##########################################################################################

set TECH_FILE \
    "${TECH_ROOT}/tf/saed05nm_1p1mi15me.tf"

set MAP_FILE \
    "${TECH_ROOT}/map/saed05nm_1p1mi15me_tf_itf_tluplus.map"

set TLUPLUS_MAX_FILE \
    "${TECH_ROOT}/tlup/saed05nm_1p1mi15me_RCmax.tlup"

set TLUPLUS_MIN_FILE \
    "${TECH_ROOT}/tlup/saed05nm_1p1mi15me_RCmin.tlup"

set TLUPLUS_NOM_FILE \
    "${TECH_ROOT}/tlup/saed05nm_1p1mi15me_RCnom.tlup"

set GDS_MAP_FILE \
    "${TECH_ROOT}/map/saed05nm_1p1mi15me_gdsin_gdsout.map"


##########################################################################################
# SAED05 PHYSICAL-DESIGN TECHNOLOGY CONSTANTS
#
# IMPORTANT:
#
# The variables below may LOOK like parameters that could be optimized, but
# they are NOT project design-space variables.
#
# They describe requirements, conventions, or recommended values of the
# SAED05 technology.
#
# >>> STUDENTS: DO NOT MODIFY THESE VALUES <<<
#
# These are ONLY variable definitions.
#
# Commands that operate on ICC2 layers, sites, tracks, routing, or placement
# are executed later, after the physical-design library has been created.
##########################################################################################


# -----------------------------------------------------------------------------
# DOUBLE-PATTERNED METAL LAYERS
#
# SAED05 uses a colored physical-design flow on MEI through ME5.
#
# At advanced technology nodes, some layers require multiple manufacturing
# masks. The physical-design tool must therefore keep track of routing
# "colors" while placing and routing the design.
#
# Students do not need to modify or memorize these layers for the project.
# -----------------------------------------------------------------------------

set SAED05_DPT_LAYERS [list \
    MEI \
    ME1 \
    ME2 \
    ME3 \
    ME4 \
    ME5 \
]


# -----------------------------------------------------------------------------
# STANDARD-CELL PIN-COLOR ALIGNMENT LAYERS
#
# The SAED05 reference flow performs pin-color-aware legalization on these
# layers.
#
# In other words, ICC2 must consider manufacturing-mask compatibility while
# legally positioning standard cells.
#
# STUDENTS: DO NOT MODIFY.
# -----------------------------------------------------------------------------

set SAED05_PIN_COLOR_ALIGNMENT_LAYERS [list \
    MEI \
    ME1 \
    ME2 \
    ME3 \
]


# -----------------------------------------------------------------------------
# POWER/GROUND COLOR-ALIGNMENT LAYERS
#
# Power-grid geometry on these layers must also be compatible with the
# routing-track coloring used by the technology.
#
# STUDENTS: DO NOT MODIFY.
# -----------------------------------------------------------------------------

set SAED05_PG_COLOR_ALIGNMENT_LAYERS [list \
    ME1 \
    ME2 \
    ME3 \
    ME4 \
    ME5 \
]


# -----------------------------------------------------------------------------
# PREFERRED ROUTING DIRECTIONS
#
# Routing layers normally have a preferred direction.
#
# In this technology, adjacent routing layers generally alternate between
# horizontal and vertical directions. This helps the router organize wires
# and manage congestion.
#
# These lists describe the technology. The corresponding attributes are
# applied later by the ICC2 technology-setup script.
#
# STUDENTS: These are NOT optimization parameters. DO NOT MODIFY.
# -----------------------------------------------------------------------------

set SAED05_HORIZONTAL_ROUTING_LAYERS [list \
    MEI \
    ME2 \
    ME4 \
    ME6 \
    ME8 \
    ME10 \
    ME12 \
    ME14 \
    MERDL \
]

set SAED05_VERTICAL_ROUTING_LAYERS [list \
    ME1 \
    ME3 \
    ME5 \
    ME7 \
    ME9 \
    ME11 \
    ME13 \
    ME15 \
]


# -----------------------------------------------------------------------------
# PLACEMENT SITE
#
# Standard cells can only be placed at legal locations defined by the
# technology's placement-site grid.
#
# "unit" is the placement site used by this SAED05 library.
#
# STUDENTS: DO NOT MODIFY.
# -----------------------------------------------------------------------------

set SAED05_SITE_NAME "unit"


# -----------------------------------------------------------------------------
# FLOORPLAN / STANDARD-CELL ROW ARCHITECTURE
#
# Standard cells are placed into rows. Rows may sometimes be flipped to
# maintain the required orientation of wells and power rails.
#
# The SAED05 reference flow requires the first placement row NOT to be
# flipped.
#
# STUDENTS: DO NOT MODIFY.
# -----------------------------------------------------------------------------

set SAED05_FLIP_FIRST_ROW false


# -----------------------------------------------------------------------------
# TAP-CELL SPACING
#
# Tap cells periodically connect the substrate/wells to the appropriate
# bias/power nets.
#
# The SAED05 reference recommendation is:
#
#       Maximum TAP spacing = 30 um
#
# This is a technology constraint, NOT a project optimization parameter.
#
# STUDENTS: DO NOT MODIFY.
# -----------------------------------------------------------------------------

set SAED05_TAP_MAX_SPACING_UM 30.0


# -----------------------------------------------------------------------------
# ME1 COLORED ROUTING GRID
#
# ME1 uses a 12 nm routing-track offset.
#
# The official colored-track sequence begins with mask_one at this position.
#
# These values are part of the SAED05 manufacturing-aware routing setup.
#
# STUDENTS: DO NOT MODIFY.
# -----------------------------------------------------------------------------

set SAED05_ME1_TRACK_OFFSET_UM 0.012


# -----------------------------------------------------------------------------
# MEI NON-UNIFORM COLORED ROUTING GRID
#
# Unlike ME1-ME5, MEI does NOT use a simple uniform alternating-track grid.
#
# The official SAED05 track structure repeats every standard-cell row height:
#
#       0.168 um
#
# The lists below define the track offsets and corresponding mask colors
# within that repeating pattern.
#
# This is an advanced technology detail handled automatically by the flow.
#
# STUDENTS:
#   You should understand that advanced nodes may require manufacturing-aware
#   routing grids, but you do NOT need to modify these values.
# -----------------------------------------------------------------------------

set SAED05_MEI_TRACK_REPEAT_UM 0.168

set SAED05_MEI_TRACK_OFFSETS [list \
    0.000 \
    0.030 \
    0.057 \
    0.084 \
    0.111 \
    0.138 \
]

set SAED05_MEI_TRACK_MASKS [list \
    mask_one \
    mask_two \
    mask_one \
    mask_two \
    mask_one \
    mask_two \
]


# MEI special track-endpoint grid parameters used by the SAED05 reference flow.
#
# STUDENTS: DO NOT MODIFY.

set SAED05_MEI_END_GRID_STEP_UM   0.012
set SAED05_MEI_END_GRID_OFFSET_UM 0.006


##########################################################################################
# GDS LAYOUT SOURCES
#
# GDSII files contain the physical geometry of the standard cells and memory
# macros.
#
# These files are used when producing the final chip-level GDS layout.
#
# STUDENTS: DO NOT MODIFY.
##########################################################################################

set RVT_GDS \
    "${STD_RVT_ROOT}/gds/saed05rvt.gds"

set HVT_GDS \
    "${STD_HVT_ROOT}/gds/saed05hvt.gds"

set SHT_GDS \
    "${STD_SHT_ROOT}/gds/saed05sht.gds"

set MEMIP_GDS \
    "${MEMIP_ROOT}/gds/saed05memip.gds"


# -----------------------------------------------------------------------------
# LEGACY COMPATIBILITY ALIASES
#
# These names are retained because other scripts in the provided flow may
# reference them.
#
# Although they may appear redundant, do NOT remove or rename them.
# -----------------------------------------------------------------------------

set STD_CELL_GDS \
    "${RVT_GDS}"

set SRAMLP_SINGLELP_GDS \
    "${MEMIP_GDS}"


##########################################################################################
# POWER AND GROUND NET NAMES
#
# VDD : Main power net
# VSS : Main ground net
#
# These names must match the power/ground definitions used by the libraries.
#
# STUDENTS: DO NOT MODIFY.
##########################################################################################

set NDM_POWER_NET    "VDD"
set NDM_POWER_PORT   "VDD"

set NDM_GROUND_NET   "VSS"
set NDM_GROUND_PORT  "VSS"


# -----------------------------------------------------------------------------
# SAED05 WELL / BODY-BIAS PIN NAMES
#
# VBP and VBN are well/body-bias pins used by applicable SAED05 cells.
#
# These variables are defined here for use during the final power/ground
# hookup.
#
# The later flow will query the instantiated cells before attempting to
# connect these pins, since not every library cell necessarily exposes them
# in exactly the same way.
#
# STUDENTS: DO NOT MODIFY.
# -----------------------------------------------------------------------------

set NDM_NWELL_BIAS_PORT "VBP"
set NDM_PWELL_BIAS_PORT "VBN"


##########################################################################################
# END OF COMMON TECHNOLOGY SETUP
##########################################################################################
