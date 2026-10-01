##########################################################################################
# ECO — DUAL-CORE CORTEX-M0 CMSDK + SAED05
#
# PURPOSE
# -------
# This file is reserved for OPTIONAL manual ENGINEERING CHANGE ORDER (ECO)
# operations.
#
# An ECO is a targeted modification made to an already synthesized and
# physically implemented design without restarting the complete flow.
#
# Typical ECO operations include:
#
#   - Resizing a cell
#   - Replacing a cell with another drive-strength / threshold-voltage variant
#   - Inserting a buffer
#   - Repairing a specific timing problem
#   - Making a small localized physical change
#
# Unlike placement, CTS, or routing, this file does NOT contain a mandatory
# stage of the baseline flow.
#
# It is intentionally a template where manual corrections can be added when
# explicitly required.
#
#
# STUDENTS
# --------
#
# Do not add ECO commands simply to "improve" the design without identifying
# a specific problem first.
#
# A manual ECO should normally be motivated by evidence from reports, such as:
#
#   - A timing violation
#   - Excessive transition time
#   - Excessive capacitance
#   - A routing / physical issue
#
# The basic workflow should be:
#
#       1. Identify the problem.
#       2. Identify the responsible cell / net / path.
#       3. Make a small targeted ECO.
#       4. Re-run the appropriate optimization / legalization / routing.
#       5. Verify that the ECO improved the intended metric without creating
#          new violations.
#
#
# IMPORTANT
# ---------
#
# The commands below are EXAMPLES ONLY.
#
# They contain placeholders and therefore are not executable as written.
#
##########################################################################################


##########################################################################################
# EXAMPLE 1 — RESIZE A CELL
#
# size_cell replaces an existing standard cell with another compatible
# library cell.
#
# A common use is to change drive strength.
#
# Conceptually:
#
#       weaker cell  ->  stronger cell
#
# may help a slow path by improving its ability to drive the downstream load.
#
# However, stronger cells can also:
#
#   - Consume more area
#   - Consume more power
#   - Increase input capacitance seen by the previous stage
#
# Therefore upsizing is not automatically beneficial everywhere.
#
#
# <CELLS_TO_RESIZE>
#
#       Replace this placeholder with the ICC2 collection containing the
#       cell or cells to modify.
#
#
# <SAED05_REPLACEMENT_LIB_CELL>
#
#       Replace this placeholder with the desired compatible SAED05 library
#       cell.
#
# Example command structure:
##########################################################################################

# size_cell \
#     <CELLS_TO_RESIZE> \
#     <SAED05_REPLACEMENT_LIB_CELL>


##########################################################################################
# EXAMPLE 2 — INSERT A BUFFER
#
# insert_buffer adds a new buffer into an existing signal path.
#
# Buffer insertion can be useful when:
#
#   - A net drives a large capacitive load.
#   - A net has excessive fanout.
#   - Transition time is too large.
#   - A long physical connection needs to be broken into shorter stages.
#
# Conceptually:
#
#       DRIVER ---------------------- LOAD
#
# can become:
#
#       DRIVER -------- BUFFER -------- LOAD
#
# The new buffer changes both the logical netlist and the physical design.
#
#
# <NETS_OR_PINS_TO_BUFFER>
#
#       Net(s) or pin(s) where the buffer should be inserted.
#
#
# <SAED05_BUFFER_LIB_CELL>
#
#       SAED05 library buffer to insert.
#
#
# <NEW_NET_NAME>
#
#       Name assigned to the newly created net.
#
#
# <NEW_CELL_NAME>
#
#       Instance name assigned to the newly inserted buffer.
#
# Example command structure:
##########################################################################################

# insert_buffer \
#     <NETS_OR_PINS_TO_BUFFER> \
#     -lib_cell <SAED05_BUFFER_LIB_CELL> \
#     -new_net_names <NEW_NET_NAME> \
#     -new_cell_names <NEW_CELL_NAME>


##########################################################################################
# AFTER A MANUAL ECO
#
# An ECO should never be evaluated only by checking whether the command was
# accepted by ICC2.
#
# Depending on the type and location of the change, appropriate follow-up
# operations may be required, such as:
#
#   - Placement legalization
#   - ECO routing
#   - Timing analysis
#   - Routing checks
#   - PG reconnection for newly inserted cells
#   - DRC / legality verification
#
# The exact follow-up depends on the ECO being performed and should be chosen
# deliberately rather than added blindly to this template.
#
##########################################################################################
