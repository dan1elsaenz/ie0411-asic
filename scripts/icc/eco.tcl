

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
# CORRIDA 12 - ECO INCREMENTAL DE SETUP Y HOLD
#
# Objetivos:
#   - Conservar la optimizacion localizada de setup.
#   - Reparar hasta 30 endpoints de hold en tres lotes.
#   - Actualizar timing despues de cada lote.
#   - Detener nuevos lotes si setup empeora mas de 1 ps.
#   - No modificar macros SRAM ni geometria PG.
################################################################################

set ECO12_SCENARIOS {func_fast func_tt func_slow}

set ECO12_SETUP_MARGIN 0.15
set ECO12_SETUP_TOLERANCE 0.001

set ECO12_BATCH_SIZE 10
set ECO12_MAX_BATCHES 3

set ECO12_HOLD_LIB SAEDSHT05_DELL_25_FA

set ECO12_SETUP_CELL \
    {u_cmsdk_mcu_system/u_dual_cortex_m0/u_cortex_m0_1/u_cortexm0/u_top/u_sys/u_core/u_alu/U299}

set ECO12_SETUP_FROM SAEDSHT05_MUX2_X1_FB
set ECO12_SETUP_TO SAEDRVT05_MUX2_X1_FB


################################################################################
# VALIDACION INICIAL
################################################################################

if {![info exists REPORTS_DIR] || ![info exists DESIGN_NAME]} {
    error "ECO12: REPORTS_DIR o DESIGN_NAME no definidos"
}

file mkdir $REPORTS_DIR

set eco12_log \
    [open "${REPORTS_DIR}/${DESIGN_NAME}.eco12.rpt" w]

set eco12_scenarios [get_scenarios $ECO12_SCENARIOS]

if {[sizeof_collection $eco12_scenarios] != 3} {
    close $eco12_log
    error "ECO12: escenarios MMMC incompletos"
}


################################################################################
# FUNCION PARA CONSULTAR EL PEOR SLACK
################################################################################

proc eco12_worst {delay scenarios} {

    set paths [get_timing_paths \
        -delay_type $delay \
        -scenarios $scenarios \
        -max_paths 1]

    if {[sizeof_collection $paths] == 0} {
        return "NA"
    }

    return [get_attribute \
        [index_collection $paths 0] slack]
}


################################################################################
# FINALIZACION INCREMENTAL
################################################################################

proc eco12_finish {} {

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

    set bp [get_pins -quiet -hierarchical \
        "*/$NDM_NWELL_BIAS_PORT"]

    set bn [get_pins -quiet -hierarchical \
        "*/$NDM_PWELL_BIAS_PORT"]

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
# ESTADO INICIAL
################################################################################

update_timing

set eco12_initial_setup \
    [eco12_worst max $eco12_scenarios]

set eco12_initial_hold \
    [eco12_worst min $eco12_scenarios]

puts $eco12_log "ECO12: inicio"

puts $eco12_log \
    "INICIAL setup=$eco12_initial_setup hold=$eco12_initial_hold"


################################################################################
# SETUP ECO
#
# Mantener la sustitucion localizada de la corrida anterior.
################################################################################

set setup_cell [get_cells -quiet $ECO12_SETUP_CELL]

set setup_lib \
    [get_lib_cells -quiet */$ECO12_SETUP_TO]

if {
    [sizeof_collection $setup_cell] == 1 &&
    [sizeof_collection $setup_lib] > 0
} {

    set old_ref [get_attribute $setup_cell ref_name]

    if {$old_ref eq $ECO12_SETUP_FROM} {

        size_cell \
            $setup_cell \
            [index_collection $setup_lib 0]

        eco12_finish

        puts $eco12_log \
            "SETUP: sustitucion aplicada $ECO12_SETUP_CELL"

    } else {

        puts $eco12_log \
            "SETUP: omitido, referencia actual $old_ref"
    }

} else {

    puts $eco12_log \
        "SETUP: omitido, instancia o libreria no disponible"
}


################################################################################
# REFERENCIA DE SETUP DESPUES DE LA SUSTITUCION
#
# Los lotes de hold se comparan contra esta referencia.
################################################################################

update_timing

set eco12_setup_reference \
    [eco12_worst max $eco12_scenarios]

puts $eco12_log \
    "SETUP referencia=$eco12_setup_reference"


################################################################################
# HOLD ECO
#
# Hasta tres lotes de diez endpoints.
# No repetir endpoints.
# Verificar margen de setup antes de seleccionar.
# Detener lotes posteriores si setup empeora mas de 1 ps.
################################################################################

set delay_lib \
    [get_lib_cells -quiet */$ECO12_HOLD_LIB]

if {[sizeof_collection $delay_lib] == 0} {
    close $eco12_log
    error "ECO12: celda de retardo no disponible"
}

set eco12_used [dict create]

for {set batch 1} \
    {$batch <= $ECO12_MAX_BATCHES} \
    {incr batch} {

    update_timing

    set current_setup \
        [eco12_worst max $eco12_scenarios]

    # Detener si un lote anterior degrado demasiado setup.
    if {
        $current_setup ne "NA" &&
        $eco12_setup_reference ne "NA"
    } {

        set degradation [expr {
            double($eco12_setup_reference) -
            double($current_setup)
        }]

        if {$degradation > $ECO12_SETUP_TOLERANCE} {

            puts $eco12_log \
                "STOP: degradacion de setup antes del lote $batch"

            break
        }
    }

    set targets [list]

    set paths [get_timing_paths \
        -delay_type min \
        -scenarios $eco12_scenarios \
        -slack_lesser_than 0 \
        -max_paths 1000 \
        -nworst 1]

    foreach_in_collection p $paths {

        set ep [get_attribute $p endpoint]

        if {[get_attribute $ep object_class] ne "pin"} {
            continue
        }

        set name [get_object_name $ep]

        # Solo entradas D de registros.
        if {![string match "*/D" $name]} {
            continue
        }

        # No repetir endpoints.
        if {[dict exists $eco12_used $name]} {
            continue
        }

        set owner [get_cells -of_objects $ep]

        if {[sizeof_collection $owner] != 1} {
            continue
        }

        # No intervenir macros SRAM.
        if {[get_attribute $owner is_hard_macro] eq "true"} {
            continue
        }

        # Consultar margen de setup del endpoint.
        set sp [get_timing_paths \
            -delay_type max \
            -scenarios $eco12_scenarios \
            -to $ep \
            -max_paths 1]

        if {[sizeof_collection $sp] == 0} {
            continue
        }

        set margin \
            [get_attribute [index_collection $sp 0] slack]

        if {$margin eq "" ||
            ![string is double -strict $margin]} {
            continue
        }

        if {$margin < $ECO12_SETUP_MARGIN} {
            continue
        }

        lappend targets $name

        dict set eco12_used $name 1

        puts $eco12_log \
            "LOTE $batch candidato=$name setup=$margin"

        if {[llength $targets] >= $ECO12_BATCH_SIZE} {
            break
        }
    }

    puts $eco12_log \
        "LOTE $batch endpoints=[llength $targets]"

    if {[llength $targets] == 0} {
        break
    }

    # Insertar retardo en los endpoints seleccionados.
    insert_buffer \
        [get_pins $targets] \
        -lib_cell [index_collection $delay_lib 0]

    # Legalizacion y routing incremental.
    eco12_finish

    set after_setup \
        [eco12_worst max $eco12_scenarios]

    set after_hold \
        [eco12_worst min $eco12_scenarios]

    puts $eco12_log \
        "LOTE $batch setup=$after_setup hold=$after_hold"

    flush $eco12_log

    # Comprobar inmediatamente el efecto del lote.
    if {
        $after_setup ne "NA" &&
        $eco12_setup_reference ne "NA"
    } {

        set degradation [expr {
            double($eco12_setup_reference) -
            double($after_setup)
        }]

        if {$degradation > $ECO12_SETUP_TOLERANCE} {

            puts $eco12_log \
                "STOP: setup empeoro mas de 1 ps tras lote $batch"

            break
        }
    }
}


################################################################################
# RESUMEN FINAL
################################################################################

update_timing

set eco12_final_setup \
    [eco12_worst max $eco12_scenarios]

set eco12_final_hold \
    [eco12_worst min $eco12_scenarios]

puts $eco12_log \
    "FINAL setup=$eco12_final_setup hold=$eco12_final_hold"

puts $eco12_log \
    "IR DROP: pads virtuales adicionales configurados en IRdrop.tcl"

puts $eco12_log "ECO12: fin"

close $eco12_log

