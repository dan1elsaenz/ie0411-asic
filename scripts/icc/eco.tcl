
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


##########################################################################################
# CORRIDA 10 — ECO LIMITADO DE SETUP Y HOLD
#
# Objetivo:
#   - Mejorar un camino critico de setup.
#   - Reparar hasta 10 endpoints de hold.
#   - Preservar el floorplan y la red PG.
#   - Mantener el periodo de reloj de 3.9 ns.
#
# Restricciones:
#   - No modificar macros SRAM.
#   - No realizar upsizing masivo.
#   - No insertar buffers en endpoints sin margen de setup.
#   - No cambiar la topologia de alimentacion.
#
##########################################################################################

set ECO10_SETUP_CELL \
    {u_cmsdk_mcu_system/u_dual_cortex_m0/u_cortex_m0_1/u_cortexm0/u_top/u_sys/u_core/u_alu/U299}

set ECO10_SETUP_FROM SAEDSHT05_MUX2_X1_FB
set ECO10_SETUP_TO   SAEDRVT05_MUX2_X1_FB

set ECO10_MAX_HOLD 10
set ECO10_SETUP_MARGIN 0.15
set ECO10_HOLD_LIB SAEDSHT05_DELL_25_FA

set ECO10_SCENARIOS {func_fast func_tt func_slow}

set ECO10_LOG \
    "${REPORTS_DIR}/${DESIGN_NAME}.eco10.rpt"


##########################################################################################
# ECO FINALIZATION
##########################################################################################

proc eco10_finish {} {

    global NDM_POWER_NET
    global NDM_GROUND_NET
    global NDM_POWER_PORT
    global NDM_GROUND_PORT
    global NDM_NWELL_BIAS_PORT
    global NDM_PWELL_BIAS_PORT

    legalize_placement -incremental

    connect_pg_net \
        -net $NDM_POWER_NET \
        [get_pins -hierarchical "*/$NDM_POWER_PORT"]

    connect_pg_net \
        -net $NDM_GROUND_NET \
        [get_pins -hierarchical "*/$NDM_GROUND_PORT"]

    set vbp [get_pins -quiet -hierarchical "*/$NDM_NWELL_BIAS_PORT"]
    set vbn [get_pins -quiet -hierarchical "*/$NDM_PWELL_BIAS_PORT"]

    if {[sizeof_collection $vbp] > 0} {
        connect_pg_net -net $NDM_POWER_NET $vbp
    }

    if {[sizeof_collection $vbn] > 0} {
        connect_pg_net -net $NDM_GROUND_NET $vbn
    }

    route_eco
    update_timing
}


##########################################################################################
# INITIAL VALIDATION
##########################################################################################

if {![info exists REPORTS_DIR]} {
    error "ECO10: REPORTS_DIR no esta definido"
}

if {![info exists DESIGN_NAME]} {
    error "ECO10: DESIGN_NAME no esta definido"
}

set eco10_scenarios [get_scenarios $ECO10_SCENARIOS]

if {[sizeof_collection $eco10_scenarios] != 3} {
    error "ECO10: no estan disponibles los tres escenarios requeridos"
}

set eco10_f [open $ECO10_LOG w]

puts $eco10_f "ECO10: inicio"
puts $eco10_f "Periodo objetivo: 3.9 ns"
puts $eco10_f "Maximo endpoints hold: $ECO10_MAX_HOLD"

update_timing


##########################################################################################
# SETUP ECO — ONE TARGETED CELL
##########################################################################################

set setup_cell [get_cells -quiet $ECO10_SETUP_CELL]
set setup_lib [get_lib_cells -quiet */$ECO10_SETUP_TO]

if {
    [sizeof_collection $setup_cell] == 1 &&
    [sizeof_collection $setup_lib] > 0
} {

    set old_ref [get_attribute $setup_cell ref_name]

    if {$old_ref eq $ECO10_SETUP_FROM} {

        puts $eco10_f "SETUP: sustitucion candidata"
        puts $eco10_f "Instancia: $ECO10_SETUP_CELL"
        puts $eco10_f "Original: $old_ref"
        puts $eco10_f "Nueva: $ECO10_SETUP_TO"

        if {[catch {
            size_cell \
                $setup_cell \
                [index_collection $setup_lib 0]

            eco10_finish
        } eco10_err]} {

            puts $eco10_f "ERROR SETUP: $eco10_err"
            close $eco10_f
            error "ECO10: fallo la modificacion de setup: $eco10_err"
        }

        puts $eco10_f "SETUP: modificacion aplicada"

    } else {

        puts $eco10_f \
            "SETUP omitido: referencia actual $old_ref"

    }

} else {

    puts $eco10_f \
        "SETUP omitido: instancia o celda RVT no disponible"

}


##########################################################################################
# HOLD ECO — SELECT UP TO 10 STANDARD-CELL ENDPOINTS
##########################################################################################

update_timing

set hold_lib [get_lib_cells -quiet */$ECO10_HOLD_LIB]
set hold_targets [list]

if {[sizeof_collection $hold_lib] > 0} {

    set hold_paths [get_timing_paths \
        -delay_type min \
        -scenarios $eco10_scenarios \
        -slack_lesser_than 0 \
        -max_paths 500 \
        -nworst 1]

    foreach_in_collection path $hold_paths {

        set ep [get_attribute $path endpoint]

        if {[get_attribute $ep object_class] ne "pin"} {
            continue
        }

        set ep_name [get_object_name $ep]

        # Solo entradas D de registros.
        if {![string match "*/D" $ep_name]} {
            continue
        }

        # Evitar endpoints duplicados.
        if {[lsearch -exact $hold_targets $ep_name] >= 0} {
            continue
        }

        set owner [get_cells -of_objects $ep]

        if {[sizeof_collection $owner] != 1} {
            continue
        }

        # No modificar macros.
        if {[get_attribute $owner is_hard_macro] eq "true"} {
            continue
        }

        # Verificar margen de setup.
        set setup_paths [get_timing_paths \
            -delay_type max \
            -scenarios $eco10_scenarios \
            -to $ep \
            -max_paths 1]

        if {[sizeof_collection $setup_paths] == 0} {
            continue
        }

        set setup_slack \
            [get_attribute [index_collection $setup_paths 0] slack]

        if {$setup_slack < $ECO10_SETUP_MARGIN} {
            continue
        }

        lappend hold_targets $ep_name

        puts $eco10_f \
            "HOLD candidato: $ep_name setup_slack=$setup_slack"

        if {[llength $hold_targets] >= $ECO10_MAX_HOLD} {
            break
        }
    }

    puts $eco10_f \
        "HOLD: [llength $hold_targets] endpoints seleccionados"

    if {[llength $hold_targets] > 0} {

        if {[catch {

            insert_buffer \
                [get_pins $hold_targets] \
                -lib_cell [index_collection $hold_lib 0]

            eco10_finish

        } eco10_err]} {

            puts $eco10_f "ERROR HOLD: $eco10_err"
            close $eco10_f
            error "ECO10: fallo la reparacion de hold: $eco10_err"
        }

        puts $eco10_f \
            "HOLD: insercion y routing incremental completados"

    } else {

        puts $eco10_f \
            "HOLD: no se encontraron endpoints elegibles"

    }

} else {

    puts $eco10_f \
        "HOLD omitido: celda $ECO10_HOLD_LIB no disponible"

}


##########################################################################################
# FINAL TIMING SUMMARY
##########################################################################################

update_timing

set final_setup [get_timing_paths \
    -delay_type max \
    -scenarios $eco10_scenarios \
    -max_paths 1]

set final_hold [get_timing_paths \
    -delay_type min \
    -scenarios $eco10_scenarios \
    -max_paths 1]

if {[sizeof_collection $final_setup] > 0} {

    puts $eco10_f \
        "Peor slack setup: [get_attribute [index_collection $final_setup 0] slack]"

}

if {[sizeof_collection $final_hold] > 0} {

    puts $eco10_f \
        "Peor slack hold: [get_attribute [index_collection $final_hold 0] slack]"

}

puts $eco10_f "ECO10: fin"

close $eco10_f

