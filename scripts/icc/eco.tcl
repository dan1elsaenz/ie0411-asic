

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


################################################################################
# CORRIDA 11 - ECO INCREMENTAL DE TIMING
#
# Se conserva integramente la plantilla anterior.
# NO modifica geometria PG ni las macros SRAM.
################################################################################

set ECO11_SCENARIOS {func_fast func_tt func_slow}
set ECO11_SETUP_MARGIN 0.15
set ECO11_BATCH_SIZE 10
set ECO11_MAX_BATCHES 3
set ECO11_HOLD_LIB SAEDSHT05_DELL_25_FA

set ECO11_SETUP_CELL \
    {u_cmsdk_mcu_system/u_dual_cortex_m0/u_cortex_m0_1/u_cortexm0/u_top/u_sys/u_core/u_alu/U299}

set ECO11_SETUP_FROM SAEDSHT05_MUX2_X1_FB
set ECO11_SETUP_TO SAEDRVT05_MUX2_X1_FB

if {![info exists REPORTS_DIR] || ![info exists DESIGN_NAME]} {
    error "ECO11: REPORTS_DIR o DESIGN_NAME no definidos"
}

set eco11_log [open "${REPORTS_DIR}/${DESIGN_NAME}.eco11.rpt" w]
set eco11_scenarios [get_scenarios $ECO11_SCENARIOS]

if {[sizeof_collection $eco11_scenarios] != 3} {
    close $eco11_log
    error "ECO11: escenarios MMMC incompletos"
}

proc eco11_worst {delay scenarios} {
    set paths [get_timing_paths \
        -delay_type $delay \
        -scenarios $scenarios \
        -max_paths 1]

    if {[sizeof_collection $paths] == 0} {
        return "NA"
    }

    return [get_attribute [index_collection $paths 0] slack]
}

proc eco11_finish {} {
    global NDM_POWER_NET NDM_GROUND_NET
    global NDM_POWER_PORT NDM_GROUND_PORT
    global NDM_NWELL_BIAS_PORT NDM_PWELL_BIAS_PORT

    legalize_placement -incremental

    connect_pg_net \
        -net $NDM_POWER_NET \
        [get_pins -hierarchical "*/$NDM_POWER_PORT"]

    connect_pg_net \
        -net $NDM_GROUND_NET \
        [get_pins -hierarchical "*/$NDM_GROUND_PORT"]

    set bp [get_pins -quiet -hierarchical "*/$NDM_NWELL_BIAS_PORT"]
    set bn [get_pins -quiet -hierarchical "*/$NDM_PWELL_BIAS_PORT"]

    if {[sizeof_collection $bp] > 0} {
        connect_pg_net -net $NDM_POWER_NET $bp
    }

    if {[sizeof_collection $bn] > 0} {
        connect_pg_net -net $NDM_GROUND_NET $bn
    }

    route_eco
    update_timing
}

################################################################################
# SETUP ECO
#
# Unica sustitucion de setup ya ejecutada en corrida 10.
# Solo se aplica si la instancia y su referencia original coinciden.
################################################################################

update_timing

puts $eco11_log \
    "ANTES setup=[eco11_worst max $eco11_scenarios] hold=[eco11_worst min $eco11_scenarios]"

set c [get_cells -quiet $ECO11_SETUP_CELL]
set lib [get_lib_cells -quiet */$ECO11_SETUP_TO]

if {[sizeof_collection $c] == 1 && [sizeof_collection $lib] > 0} {

    if {[get_attribute $c ref_name] eq $ECO11_SETUP_FROM} {

        size_cell $c [index_collection $lib 0]
        eco11_finish

        puts $eco11_log \
            "SETUP: reemplazo aplicado $ECO11_SETUP_CELL"

    } else {
        puts $eco11_log "SETUP: omitido, referencia diferente"
    }

} else {
    puts $eco11_log \
        "SETUP: omitido, instancia o libreria no disponible"
}

################################################################################
# HOLD ECO
#
# Tres lotes de hasta diez endpoints.
# Recalcula timing despues de cada lote.
# No repite endpoints ya modificados.
################################################################################

set delay_lib [get_lib_cells -quiet */$ECO11_HOLD_LIB]
set used [dict create]

if {[sizeof_collection $delay_lib] == 0} {
    close $eco11_log
    error "ECO11: celda de retardo $ECO11_HOLD_LIB no disponible"
}

for {set batch 1} {$batch <= $ECO11_MAX_BATCHES} {incr batch} {

    update_timing

    set targets [list]

    set paths [get_timing_paths \
        -delay_type min \
        -scenarios $eco11_scenarios \
        -slack_lesser_than 0 \
        -max_paths 1000 \
        -nworst 1]

    foreach_in_collection p $paths {

        set ep [get_attribute $p endpoint]

        if {[get_attribute $ep object_class] ne "pin"} {
            continue
        }

        set name [get_object_name $ep]

        if {![string match "*/D" $name]} {
            continue
        }

        if {[dict exists $used $name]} {
            continue
        }

        set owner [get_cells -of_objects $ep]

        if {[sizeof_collection $owner] != 1} {
            continue
        }

        if {[get_attribute $owner is_hard_macro] eq "true"} {
            continue
        }

        set sp [get_timing_paths \
            -delay_type max \
            -scenarios $eco11_scenarios \
            -to $ep \
            -max_paths 1]

        if {[sizeof_collection $sp] == 0} {
            continue
        }

        set margin \
            [get_attribute [index_collection $sp 0] slack]

        if {$margin eq "" || $margin < $ECO11_SETUP_MARGIN} {
            continue
        }

        lappend targets $name
        dict set used $name 1

        puts $eco11_log \
            "Lote $batch candidato: $name setup=$margin"

        if {[llength $targets] >= $ECO11_BATCH_SIZE} {
            break
        }
    }

    puts $eco11_log \
        "Lote $batch: [llength $targets] endpoints"

    if {[llength $targets] == 0} {
        break
    }

    insert_buffer \
        [get_pins $targets] \
        -lib_cell [index_collection $delay_lib 0]

    eco11_finish

    puts $eco11_log \
        "Lote $batch: setup=[eco11_worst max $eco11_scenarios] hold=[eco11_worst min $eco11_scenarios]"

    flush $eco11_log
}

################################################################################
# FINAL SUMMARY
################################################################################

puts $eco11_log \
    "FINAL setup=[eco11_worst max $eco11_scenarios] hold=[eco11_worst min $eco11_scenarios]"

puts $eco11_log \
    "PG: sin cambios fisicos. La reparacion IR requiere editar powerplan.tcl por separado."

close $eco11_log

