##########################################################################################
# PROJECT CONFIGURATION — CORTEX-M0 CMSDK DUAL-CORE + SAED05
#
# PURPOSE
# -------
# This file contains the main project-level configuration parameters used by
# the synthesis and physical-design scripts.
#
# Unlike common_setup.tcl, which mainly describes the SAED05 technology, this
# file describes THIS PARTICULAR DESIGN and its implementation targets.
#
# It defines:
#
#   - Top-level design name
#   - RTL locations
#   - Technology-library location
#   - Functional configuration
#   - SRAM configuration
#   - Timing constraints
#   - Floorplan dimensions
#   - Power budget
#   - Power-distribution-network parameters
#   - Signal-routing limits
#   - Clock-routing limits
#
# STUDENTS:
#
# Some parameters in this file are FIXED because they define the provided
# design and technology setup.
#
# Other parameters are DESIGN CHOICES that may be modified during experiments
# when explicitly requested by the project instructions.
#
# Read the comments in each section carefully before changing anything.
##########################################################################################


##########################################################################################
# TOP-LEVEL DESIGN
#
# DESIGN_NAME specifies the Verilog module that will be synthesized and
# physically implemented.
#
# DESIGN is provided as an alias because other scripts in the flow use that
# variable name.
#
# >>> STUDENTS: DO NOT MODIFY <<<
#
# Changing the top-level module would change the design being implemented and
# would make the provided scripts inconsistent with the project.
##########################################################################################

set DESIGN_NAME "cmsdk_mcu_system_sram_top"
set DESIGN      $DESIGN_NAME


##########################################################################################
# RTL SOURCE LOCATIONS
#
# RTL_ROOT points to the provided RTL source tree for the Cortex-M0 CMSDK
# system used in this project.
#
# The additional variables identify important portions of that RTL tree:
#
#   CMSDK_ROOT
#       Root of the CMSDK RTL.
#
#   CORTEXM0_ROOT
#       RTL associated with the Cortex-M0 processor cores.
#
#   TECH_RTL_ROOT
#       SAED05-specific technology RTL used by the design.
#
# >>> STUDENTS: DO NOT MODIFY <<<
#
# These paths point to the course installation shared by all students.
##########################################################################################

set RTL_ROOT \
    "/share/synopsys/libs/ie0411/CORTEX_M0_CMSDK_SAED05_SRAM_DUAL_CORE/rtl"

set CMSDK_ROOT     "${RTL_ROOT}"
set CORTEXM0_ROOT  "${RTL_ROOT}/cores"
set TECH_RTL_ROOT  "${RTL_ROOT}/tech/saed05"


##########################################################################################
# SAED05 EDK LOCATION
#
# DESIGN_REF_PATH must point to the directory containing the SAED05 technology
# libraries used by the project:
#
#   SAED05nm_EDK_STD_RVT
#       Regular-Vt standard-cell library
#
#   SAED05nm_EDK_STD_HVT
#       High-Vt standard-cell library
#
#   SAED05nm_EDK_STD_SHT
#       Super-High-Vt standard-cell library
#
#   SAED05nm_EDK_MEMIP
#       Memory macros
#
#   SAED05nm_EDK_TECH_DATA
#       Physical technology and parasitic information
#
# If the environment variable SAED05_ROOT exists, it takes precedence over
# the default course installation path.
#
# This allows the same scripts to work with another valid installation of the
# SAED05 EDK without editing the project scripts.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

if {[info exists ::env(SAED05_ROOT)]} {
    set DESIGN_REF_PATH $::env(SAED05_ROOT)
} else {
    set DESIGN_REF_PATH "/share/synopsys/libs/SAED05_EDK"
}


##########################################################################################
# FUNCTIONAL CONFIGURATION
#
# These variables describe the RTL configuration used by the provided system.
#
#   INCLUDE_DEBUG
#       Enables the Cortex-M0 debug infrastructure.
#
#   INCLUDE_DMA
#       Controls inclusion of DMA functionality.
#
#   USE_CLOCK_GATING
#       Controls whether the corresponding flow option for clock gating is
#       enabled.
#
# >>> STUDENTS: DO NOT MODIFY <<<
#
# These values define the baseline hardware configuration used throughout the
# project. Changing them could alter the synthesized design and invalidate
# comparisons with the provided baseline.
##########################################################################################

set INCLUDE_DEBUG      1
set INCLUDE_DMA        0
set USE_CLOCK_GATING   false


##########################################################################################
# INTEGRATED DATA SRAM
#
# The design contains a shared 4 KiB data SRAM.
#
# Organization:
#
#   Total capacity : 4 KiB
#   Number of banks: 2
#   Bank depth     : 512 words
#   Word width     : 32 bits
#
# The available SAED05 SRAM macro is:
#
#       MEMIP1RW512x8
#
# Each macro stores:
#
#       512 words x 8 bits
#
# Four macros are therefore required in parallel to construct one 32-bit-wide
# memory bank:
#
#       4 byte lanes x 8 bits = 32 bits
#
# With two memory banks:
#
#       2 banks x 4 macros/bank = 8 SRAM macros
#
# >>> STUDENTS: DO NOT MODIFY THE SRAM TYPE OR MACRO COUNT <<<
#
# These values correspond to the memory architecture instantiated by the
# provided RTL.
##########################################################################################

set SRAM_MACRO_REF   "MEMIP1RW512x8"
set SRAM_MACRO_COUNT 8


# -----------------------------------------------------------------------------
# SRAM PLACEMENT KEEPOUT
#
# A placement keepout reserves empty space around each SRAM macro so that
# standard cells cannot be placed immediately adjacent to it.
#
# This provides additional room around the hard macros for routing and
# physical-design operations.
#
# The SAED05 memory databook example uses approximately:
#
#   Horizontal:
#
#       20 placement sites x 0.024 um/site = 0.480 um
#
#   Vertical:
#
#       5 standard-cell rows x 0.168 um/row = 0.840 um
#
# The baseline project uses 2.0 um, which is intentionally more conservative.
#
# STUDENTS:
#
# This is a PHYSICAL-DESIGN PARAMETER and can influence placement,
# routability, congestion, and available standard-cell area.
#
# Keep the provided value for the baseline implementation. New values may be explored later 
# -----------------------------------------------------------------------------

set SRAM_KEEPOUT_UM 2.0


##########################################################################################
# TIMING TARGETS
#
# These parameters define the timing environment used during synthesis and
# physical design.
#
# Timing constraints strongly influence the decisions made by the EDA tools.
#
# For example, a more aggressive clock period may require:
#
#   - Faster cells
#   - Additional buffering
#   - More aggressive optimization
#   - Increased area
#   - Increased power
#
# STUDENTS:
#
# Keep the provided values for the baseline flow.
#
# CLOCK_PERIOD_NS is an important DESIGN-SPACE EXPLORATION parameter and may
# be modified later when investigating the performance limits of the design.
#
# Do not modify the remaining values unless explicitly instructed.
##########################################################################################


# -----------------------------------------------------------------------------
# Main system clock
#
# Baseline clock period:
#
#       20 ns = 50 MHz
#
# This is intentionally conservative for the initial implementation.
#
# STUDENTS:
#   Keep 20 ns for the baseline.
#   This may later be changed when exploring performance.
# -----------------------------------------------------------------------------

set CLOCK_PERIOD_NS      3.859025            


# -----------------------------------------------------------------------------
# SWD / debug clock
#
# This clock is associated with the Serial Wire Debug interface.
#
# >>> STUDENTS: DO NOT MODIFY <<<
# -----------------------------------------------------------------------------

set SWCLOCK_PERIOD_NS    100.0


# -----------------------------------------------------------------------------
# Clock uncertainty
#
# Clock uncertainty reserves timing margin for effects such as clock variation
# and imperfections that are not represented by an ideal clock.
#
# >>> STUDENTS: DO NOT MODIFY <<<
# -----------------------------------------------------------------------------

set CLOCK_UNCERTAINTY_NS 0.05


# -----------------------------------------------------------------------------
# Input transition
#
# Models a finite transition time for signals entering the block instead of
# assuming ideal instantaneous input transitions.
#
# >>> STUDENTS: DO NOT MODIFY <<<
# -----------------------------------------------------------------------------

set INPUT_TRANSITION_NS  0.02


# -----------------------------------------------------------------------------
# Output load
#
# cmsdk_mcu_system_sram_top is treated as a block-level design boundary.
#
# OUTPUT_LOAD_PF represents the capacitive load that the environment places
# on the block's output ports.
#
# >>> STUDENTS: DO NOT MODIFY <<<
# -----------------------------------------------------------------------------

set OUTPUT_LOAD_PF       0.05


##########################################################################################
# PHYSICAL DESIGN — FLOORPLAN DIMENSIONS
#
# These parameters determine the initial physical dimensions of the design.
#
# The floorplan script creates:
#
#   1. A rectangular CORE where standard cells and macros are implemented.
#   2. A larger DIE surrounding that core.
#
# The core-to-die offsets create space between the core and the die boundary.
#
# STUDENTS:
#
# Keep these values for the provided baseline implementation.
#
# Core dimensions are important PHYSICAL-DESIGN PARAMETERS. Changing them
# changes placement density and can strongly affect:
#
#   - Congestion
#   - Wirelength
#   - Timing
#   - Routability
#   - Power-grid implementation
#
# They may therefore become useful design-space exploration parameters later
# in the project if explicitly requested.
##########################################################################################


# -----------------------------------------------------------------------------
# Core dimensions
#
# These define the intended width and height of the placement core.
# -----------------------------------------------------------------------------

set CORE_WIDTH_UM   191.496
set CORE_HEIGHT_UM  153.048

# -----------------------------------------------------------------------------
# Core-to-die offsets
#
# These define the distance between each edge of the placement core and the
# corresponding die boundary.
#
# The Y offset is deliberately aligned to the SAED05 standard-cell row grid:
#
#       15.120 um / 0.168 um per row = 90 rows
#
# Keeping the floorplan aligned with the technology placement grid avoids
# illegal row geometry.
#
# Keep the provided values for the baseline implementation. 
# -----------------------------------------------------------------------------

set CORE_OFFSET_X_UM 15.000
set CORE_OFFSET_Y_UM 15.120


# -----------------------------------------------------------------------------
# Resulting die dimensions
#
# These values are calculated automatically from the core dimensions and
# offsets:
#
#       DIE_WIDTH  = CORE_WIDTH  + 2 x CORE_OFFSET_X
#       DIE_HEIGHT = CORE_HEIGHT + 2 x CORE_OFFSET_Y
#
# STUDENTS:
#   Do not edit these expressions directly.
#   If the floorplan dimensions are intentionally changed, modify the
#   corresponding CORE_* or CORE_OFFSET_* variables above.
# -----------------------------------------------------------------------------

set DIE_WIDTH_UM \
    [expr {$CORE_WIDTH_UM + 2.0 * $CORE_OFFSET_X_UM}]

set DIE_HEIGHT_UM \
    [expr {$CORE_HEIGHT_UM + 2.0 * $CORE_OFFSET_Y_UM}]


##########################################################################################
# POWER ANALYSIS
#
# POWER_BUDGET_MW provides an initial power target for later power-grid and
# IR-drop experiments.
#
# It does not directly describe the actual power consumed by the implemented
# design. Actual power must be estimated from the resulting implementation.
#
# STUDENTS:
#
# Keep the provided value for the baseline flow.
#
# This may become an experimental parameter when studying the relationship
# between power demand and power-grid robustness.
##########################################################################################

set POWER_BUDGET_MW 75


##########################################################################################
# SAED05 POWER-DISTRIBUTION NETWORK PARAMETERS
#
# The power-distribution network (PDN) carries VDD and VSS throughout the
# physical design.
#
# Baseline architecture:
#
#       ME14 / ME15 : Core power ring
#
#       ME12 / ME13 : Coarse upper-metal power mesh
#
#       ME1         : Local vertical VDD/VSS straps
#
#       MEI         : Standard-cell VDD/VSS rails
#
# The lower-level MEI + ME1 portion follows the SAED05 reference
# recommendations.
#
# STUDENTS:
#
# Keep all values below unchanged for the baseline implementation.
#
# Some upper-metal power-grid parameters are meaningful design choices that
# may later be explored when studying:
#
#   - IR drop
#   - Routing congestion
#   - Metal utilization
#   - Power-grid robustness
#
# Do not modify them unless that exploration is explicitly requested.
##########################################################################################


# -----------------------------------------------------------------------------
# CORE POWER RING
#
# The core ring forms a wide VDD/VSS structure around the perimeter of the
# core and provides a major distribution path for power entering the block.
#
# Horizontal portions use ME14.
# Vertical portions use ME15.
#
# The width, spacing, and offset determine the geometry of the ring.
#
# STUDENTS:
#   Keep these values for the baseline.
#   They may become PG design-space parameters in later experiments.
# -----------------------------------------------------------------------------

set PG_RING_H_LAYER       ME14
set PG_RING_V_LAYER       ME15

set PG_RING_WIDTH_UM      1.0
set PG_RING_SPACING_UM    0.5
set PG_RING_OFFSET_UM     5.0


# -----------------------------------------------------------------------------
# COARSE UPPER-METAL POWER MESH
#
# The mesh distributes VDD and VSS across the interior of the design.
#
# Horizontal mesh wires use ME12.
# Vertical mesh wires use ME13.
#
# These layers are above the standard-cell colored routing structure.
#
# Width:
#   Controls the width of each power strap.
#
# Pitch:
#   Controls the distance between repeated power straps.
#
# Offset:
#   Controls where the first strap appears relative to the floorplan origin.
#
# STUDENTS:
#
# Keep these values for the baseline implementation.
#
# Width and pitch are particularly important power-grid design parameters.
# They may later be adjusted based on congestion and IR-drop results.
# -----------------------------------------------------------------------------

set PG_MESH_H_LAYER       ME12
set PG_MESH_V_LAYER       ME13

set PG_MESH_WIDTH_UM      0.5
set PG_MESH_PITCH_UM      20.0

set PG_MESH_H_OFFSET_UM   10.0
set PG_MESH_V_OFFSET_UM   10.0


# -----------------------------------------------------------------------------
# STANDARD-CELL POWER RAILS
#
# Standard cells obtain local VDD/VSS from power rails running along the
# placement rows.
#
# SAED05 reference architecture:
#
#   Layer : MEI
#   Width : 0.024 um
#
# Mask/color assignment is handled explicitly later by the power-plan script.
#
# >>> STUDENTS: DO NOT MODIFY <<<
#
# These values belong to the technology-faithful lower-level power structure.
# -----------------------------------------------------------------------------

set PG_STD_CELL_LAYER          MEI
set PG_STD_CELL_RAIL_WIDTH_UM  0.024


# -----------------------------------------------------------------------------
# LOCAL VERTICAL VDD/VSS STRAPS
#
# These ME1 straps connect the local standard-cell power structure to higher
# levels of the power-distribution network.
#
# SAED05 reference recommendation:
#
#   Layer  : ME1
#   Width  : 0.024 um
#   Pitch  : 10.032 um
#   Offset : 0.012 um
#
# These values follow the SAED05 reference architecture.
#
# They replace the experimental ME5 local-stripe structure used in the
# previous physical-design attempt.
#
# >>> STUDENTS: DO NOT MODIFY <<<
#
# These parameters belong to the technology-faithful baseline power structure.
# -----------------------------------------------------------------------------

set PG_LOCAL_V_LAYER       ME1
set PG_LOCAL_V_WIDTH_UM    0.024
set PG_LOCAL_V_PITCH_UM    10.032
set PG_LOCAL_V_OFFSET_UM   0.012


# -----------------------------------------------------------------------------
# SRAM LOCAL-PG EXCLUSION MARGIN
#
# Hard SRAM macros need special treatment because local standard-cell PG
# straps should not simply pass through their physical area.
#
# PG_LOCAL_EDGE_EXPAND_UM expands the exclusion region around each SRAM used
# when constructing the local power-grid structure.
#
# IMPORTANT:
#
# This is DIFFERENT from SRAM_KEEPOUT_UM.
#
#   SRAM_KEEPOUT_UM
#       Prevents STANDARD CELLS from being placed too close to an SRAM macro.
#
#   PG_LOCAL_EDGE_EXPAND_UM
#       Prevents the LOCAL PG STRAP structure from approaching the SRAM macro
#       too closely.
#
# Keep the provided value for the baseline implementation.
# -----------------------------------------------------------------------------

set PG_LOCAL_EDGE_EXPAND_UM 5.0


##########################################################################################
# SIGNAL ROUTING LAYERS
#
# These variables restrict which metal layers ICC2 may use for normal signal
# routing.
#
# Baseline signal-routing range:
#
#       ME1 through ME10
#
# SAED05 restricts normal signal routing on the internal MEI layer.
#
# MEI may still be used locally for standard-cell pin access through the
# technology-specific routing options enabled later in ICC2.
#
# >>> STUDENTS: DO NOT MODIFY FOR THE BASELINE <<<
#
# Routing-layer limits strongly influence routing resources and congestion.
# They should only be changed in a controlled experiment.
##########################################################################################

set MIN_ROUTING_LAYER ME1
set MAX_ROUTING_LAYER ME10


##########################################################################################
# CLOCK ROUTING LAYERS
#
# Clock nets receive special treatment during Clock Tree Synthesis (CTS).
#
# For the baseline PDK-faithful implementation, the clock router is allowed
# to use:
#
#       ME1 through ME10
#
# STUDENTS:
#
# Keep this range unchanged for the baseline implementation.
#
##########################################################################################

set CTS_MIN_ROUTING_LAYER ME1
set CTS_MAX_ROUTING_LAYER ME10


##########################################################################################
# END OF PROJECT CONFIGURATION
##########################################################################################
