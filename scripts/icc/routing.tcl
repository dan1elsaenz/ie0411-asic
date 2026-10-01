##########################################################################################
# ROUTING — DUAL-CORE CORTEX-M0 CMSDK + SAED05
#
# PURPOSE
# -------
# This script performs signal routing after placement and CTS.
#
# At this stage, the physical design already contains:
#
#   - Fixed SRAM macros
#   - Standard-cell placement
#   - Clock-tree cells and clock routing
#   - Global and local power-distribution structures
#
# Routing now creates the physical metal connections for the remaining
# SIGNAL nets.
#
# The main stages are:
#
#   1. Restore the allowed signal-routing layer range.
#   2. Enable the SAED05 color-aware routing rules.
#   3. Check routability.
#   4. Perform global/detail routing with route_auto.
#   5. Remove undesirable signal shapes on MEI.
#   6. Repair the resulting routing incrementally with route_eco.
#   7. Check the routed design.
#   8. Save a post-route checkpoint.
#   9. Optimize timing / DRC using route_opt.
#  10. Perform final physical checks.
#
#
# STUDENTS
# --------
#
# The layer range and SAED05 color-aware routing settings are part of the
# validated project baseline.
#
# MIN_ROUTING_LAYER and MAX_ROUTING_LAYER are defined in project_config.tcl.
#
# The routing-layer range can be a meaningful design-space parameter in a
# controlled experiment, but the SAED05-specific color and MEI connection
# behavior should not be modified.
##########################################################################################


##########################################################################################
# ROUTING LAYERS
#
# Clear any routing-layer restrictions left by previous stages, including CTS,
# and restore the normal SIGNAL routing range:
#
#       MIN_ROUTING_LAYER
#       MAX_ROUTING_LAYER
#
# This is distinct from CTS_MIN_ROUTING_LAYER / CTS_MAX_ROUTING_LAYER, which
# control the preferred routing range of the clock network.
#
# In other words:
#
#       CTS script      -> clock-routing layer range
#       Routing script  -> general signal-routing layer range
##########################################################################################

remove_ignored_layers -all

set_ignored_layers \
    -min_routing_layer $MIN_ROUTING_LAYER \
    -max_routing_layer $MAX_ROUTING_LAYER


##########################################################################################
# SAED05 COLOR-AWARE ROUTING
#
# SAED05 uses double-patterning / colored routing on its lower metal layers.
#
# ICC2 must therefore perform routing while respecting mask/color
# compatibility.
#
# >>> STUDENTS: TECHNOLOGY-SPECIFIC — DO NOT MODIFY <<<
##########################################################################################

set_app_options \
    -name route.common.color_based_dpt_flow \
    -value true


##########################################################################################
# HARD MINIMUM ROUTING LAYER
#
# net_min_layer_mode = hard
#
# means that the minimum routing-layer restriction is treated as a hard rule
# rather than merely a routing preference.
#
# This helps prevent the signal router from moving ordinary signal routing
# below the intended project minimum.
##########################################################################################

set_app_options \
    -name route.common.net_min_layer_mode \
    -value hard


##########################################################################################
# VIAS BELOW THE MINIMUM ROUTING LAYER
#
# Even when a signal net has a hard minimum routing layer, ICC2 may need a
# limited connection below that layer to reach a cell pin.
#
# This setting permits one via below the net's minimum routing layer.
#
# It supports local access without allowing unrestricted signal routing on
# lower layers.
#
# >>> STUDENTS: DO NOT MODIFY FOR THE BASELINE FLOW <<<
##########################################################################################

set_app_options \
    -name route.common.number_of_vias_under_net_min_layer \
    -value 1


##########################################################################################
# STANDARD-CELL PIN CONNECTION ON MEI
#
# Standard-cell pins can physically exist on MEI even though normal signal
# routing may begin on a higher layer.
#
# This option allows ICC2 to create the small local via/wire structures needed
# to connect standard-cell pins on MEI to the regular routing network.
#
# This is a technology-specific access rule.
#
# >>> STUDENTS: DO NOT MODIFY <<<
##########################################################################################

set_app_options \
    -name route.common.connect_within_pins_by_layer_name \
    -value {{MEI via_wire_standard_cell_pins}}


##########################################################################################
# PRE-ROUTE CHECK
#
# Evaluate whether the current placed and clocked design appears routable
# before launching signal routing.
#
# At this point ICC2 must route around:
#
#   - SRAM macros
#   - Standard cells
#   - Clock-tree routing
#   - PG rings / meshes / straps
#   - Boundary and TAP cells
#
# A routability warning here can indicate that congestion or physical
# constraints are already problematic before detailed signal routing begins.
##########################################################################################

check_routability


##########################################################################################
# ROUTING
#
# route_auto performs the primary automatic routing of the remaining signal
# nets.
#
# Conceptually, this transforms logical connectivity such as:
#
#       output of cell A -> input of cell B
#
# into actual physical:
#
#       metal segments + vias
#
# across the chip.
#
# The resulting design must satisfy:
#
#   - Connectivity
#   - Routing-layer restrictions
#   - SAED05 coloring rules
#   - Spacing / width rules
#   - Existing PG and clock geometry
##########################################################################################

# Route all remaining signal nets.
route_auto

route_auto


##########################################################################################
# REMOVE SIGNAL ROUTING FROM MEI
#
# After route_auto, explicitly remove any SIGNAL shapes created on MEI.
#
# MEI is the very local standard-cell layer and is heavily constrained by:
#
#   - Standard-cell pin geometry
#   - VDD/VSS rails
#   - SAED05 coloring
#
# The project flow therefore does not retain ordinary signal routing on MEI.
#
# IMPORTANT:
#
# The filter contains:
#
#       net_type == signal
#
# so this command removes SIGNAL shapes only.
#
# It does NOT intentionally remove the MEI power rails belonging to VDD/VSS.
#
# >>> STUDENTS: DO NOT REMOVE THE net_type FILTER <<<
##########################################################################################

remove_shapes -verbose -force \
    [get_shapes -quiet \
        -filter "layer.name == MEI && net_type == signal"]


##########################################################################################
# ECO ROUTING REPAIR
#
# Removing MEI signal shapes can break portions of the just-created signal
# routing.
#
# route_eco performs an incremental routing repair rather than restarting the
# entire routing process from scratch.
#
# It attempts to reconnect / repair the affected nets while preserving as much
# of the existing routed solution as possible.
##########################################################################################

route_eco


##########################################################################################
# INITIAL POST-ROUTE CHECK
#
# Verify routed connectivity and routing violations after:
#
#       route_auto
#       MEI signal-shape removal
#       route_eco
#
# Review this output before post-route optimization.
##########################################################################################

check_routes


##########################################################################################
# SAVE POST-route_auto CHECKPOINT
#
# Save a design checkpoint before route_opt.
#
# This provides a useful recovery / comparison point representing the routed
# design before the final timing / DRC route optimization stage.
##########################################################################################

save_block -as ${DESIGN_NAME}_post_route_auto


##########################################################################################
# POST-ROUTE OPTIMIZATION
#
# route_opt performs timing and physical optimization on the routed design.
#
# Unlike initial routing, the purpose here is not simply to connect unrouted
# nets.
#
# ICC2 now has real routed parasitics and can optimize the implementation with
# much more accurate physical information.
#
# route_opt may therefore improve:
#
#   - Timing
#   - Routing DRC
#   - Signal integrity / physical implementation quality
#
# while preserving the routed design as much as possible.
##########################################################################################

# Timing / DRC optimization on the routed design.
route_opt


##########################################################################################
# POST-ROUTE CHECK
#
# Run check_routes again after route_opt.
#
# This is an important comparison checkpoint.
#
# The existing project notes indicate that approximately:
#
#       2715 DRCs
#
# were observed after CTS.
#
# The post-route result can therefore be compared against that earlier state
# to determine how much of the routing-related violation population has been
# resolved.
##########################################################################################

# Important checkpoint:
# compare this result against the 2715 DRCs observed after CTS.
check_routes


##########################################################################################
# POST-ROUTE QoR
#
# Capture a general Quality-of-Results report after routing and route_opt.
#
# Students should compare this report against:
#
#   - Placement QoR
#   - Post-CTS QoR
#
# to observe how timing and other implementation metrics evolve as the design
# moves from:
#
#       placement -> CTS -> routing
##########################################################################################

report_qor > "${REPORTS_DIR}/${DESIGN_NAME}.post_route_qor.rpt"


##########################################################################################
# STANDARD-CELL FILLER INSERTION
#
# FILLER CELLS
# ------------
#
# Standard-cell rows may contain small empty gaps after placement and routing.
#
# Filler cells can occupy those gaps while preserving the physical continuity
# required by the standard-cell architecture.
#
# The script searches all three SAED05 threshold-voltage families:
#
#       RVT
#       HVT
#       SHT
#
# and collects the corresponding FILL cells.
#
# The script stops if no suitable filler library cells can be found.
#
#
# IMPORTANT CURRENT FLOW STATE
# ----------------------------
#
# The actual create_stdcell_filler command below is COMMENTED OUT.
#
# Therefore this script currently:
#
#   - Verifies that filler cells exist in the libraries.
#   - Does NOT insert them.
#
# This is intentional in the provided frozen flow.
#
# >>> STUDENTS: DO NOT UNCOMMENT UNLESS EXPLICITLY INSTRUCTED <<<
##########################################################################################

set std_fillers [get_lib_cells -quiet [list \
    */SAEDRVT05_FILL_* \
    */SAEDHVT05_FILL_* \
    */SAEDSHT05_FILL_* \
]]

set filler_count [sizeof_collection $std_fillers]

puts "INFO: Found $filler_count SAED05 filler library cells"

if {$filler_count == 0} {
    error "No SAED05 standard-cell filler cells were found"
}

#create_stdcell_filler \
#    -lib_cell $std_fillers


##########################################################################################
# POWER / GROUND CONNECTIONS
#
# Normally, physical-only cells inserted after routing would also need their
# logical PG pins connected.
#
# The following VDD/VSS reconnection commands are currently COMMENTED OUT,
# consistently with the fact that filler insertion above is also disabled.
#
# They are retained here as part of the intended finalization sequence but are
# not executed by the current baseline script.
#
# >>> STUDENTS: LEAVE COMMENTED FOR THE BASELINE FLOW <<<
##########################################################################################

#connect_pg_net \
#    -net $NDM_POWER_NET \
#    [get_pins -hierarchical "*/$NDM_POWER_PORT"]

#connect_pg_net \
#    -net $NDM_GROUND_NET \
#    [get_pins -hierarchical "*/$NDM_GROUND_PORT"]


##########################################################################################
# FINAL CHECKS
#
# Perform three final verification passes on the routed design.
#
#
# 1. PLACEMENT LEGALITY
#
#       check_legality -verbose
#
# Confirms that routing / optimization has not left the cell population in an
# illegal physical state.
#
#
# 2. POWER-GRID DRC
#
#       check_pg_drc
#
# Verifies the physical design rules of the power-distribution network.
#
#
# 3. SIGNAL ROUTING
#
#       check_routes
#
# Verifies connectivity and routing-rule status after all routing operations.
#
#
# STUDENTS:
#
# Successful completion of route_auto / route_opt does NOT by itself prove
# that the final routed implementation is clean.
#
# These final checks are therefore essential when evaluating the result.
##########################################################################################

check_legality -verbose
check_pg_drc
check_routes
