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
# ECO DE SETUP
#
# Evidencia: después de route_opt quedan 2 rutas reg2out en func_slow con
# slack -0.00 (ex_ctl_reg_0_ -> flash_hsel). La ruta está dominada por
# celdas: 68 SHT (super-high-Vt) y 12 HVT de 82.
#
# Pasada 1: las celdas SHT/HVT de las rutas con slack < ECO_SETUP_TARGET_NS
# pasan a su equivalente RVT, el Vt más rápido (mismo footprint). Se repite
# hasta ECO_SETUP_VT_ITERS veces, porque al acelerar la peor ruta de un
# endpoint queda expuesta la siguiente (a 3.9 ns, la in2out a flash_hsel quedó
# en -0.0009 con 18 celdas SHT/HVT tras una sola pasada). Pasada 2: las
# celdas X1/X2 con fanout >= ECO_SETUP_FANOUT prueban X2/X4. Cada aumento
# se evalua despues de legalizar y rutear; si no mejora el peor setup,
# se restaura la referencia anterior y se repara el routing.
# Evidencia de 0e09fc9: U27 es AN2_X2 con fanout 36 en la ruta
# flash_hreadyout -> flash_hsel y quedaba fuera del filtro anterior X1.
# Va antes del ECO de
# hold para que este corrija cualquier camino corto que se acelere.
##########################################################################################

set ECO_SETUP_SCENARIOS {func_slow func_tt func_fast}
set ECO_SETUP_TARGET_NS 0.01
set ECO_SETUP_FANOUT    8
set ECO_SETUP_VT_ITERS  4
set ECO_SETUP_NWORST    5
set ECO_SETUP_RPT       ${REPORTS_DIR}/${DESIGN_NAME}.eco_setup.rpt

# Diagnostico: comparar routing y timing sin las inserciones manuales de hold.
set ECO_HOLD_ENABLE false

proc eco_setup_snapshot {stage} {
    global REPORTS_DIR DESIGN_NAME ECO_SETUP_SCENARIOS
    set prefix ${REPORTS_DIR}/${DESIGN_NAME}.eco_setup_${stage}
    # Verificaciones de solo diagnostico en el area de ECO editable.
    foreach kind {routes pg_drc pg_connectivity setup hold} {
        if {[catch {
            redirect -file ${prefix}.${kind}.rpt {
                if {$kind eq "routes"} {
                    check_routes
                } elseif {$kind eq "pg_drc"} {
                    check_pg_drc
                } elseif {$kind eq "pg_connectivity"} {
                    check_pg_connectivity
                } else {
                    set delay_type [expr {$kind eq "setup" ? "max" : "min"}]
                    report_timing -delay_type $delay_type \
                        -scenarios [get_scenarios $ECO_SETUP_SCENARIOS] \
                        -max_paths 30 -input_pins -nets -capacitance \
                        -significant_digits 6
                }
            }
        } err]} {
            puts "CI_WARNING: reporte ECO $stage/$kind fallo: $err"
        }
    }
}

# Legaliza, reconecta PG y rutea las celdas nuevas
proc eco_finish {} {
    global NDM_POWER_NET NDM_GROUND_NET NDM_POWER_PORT NDM_GROUND_PORT
    global NDM_NWELL_BIAS_PORT NDM_PWELL_BIAS_PORT

    legalize_placement -incremental

    connect_pg_net -net $NDM_POWER_NET  [get_pins -hierarchical "*/$NDM_POWER_PORT"]
    connect_pg_net -net $NDM_GROUND_NET [get_pins -hierarchical "*/$NDM_GROUND_PORT"]
    set vbp [get_pins -quiet -hierarchical "*/$NDM_NWELL_BIAS_PORT"]
    set vbn [get_pins -quiet -hierarchical "*/$NDM_PWELL_BIAS_PORT"]
    if {[sizeof_collection $vbp] > 0} { connect_pg_net -net $NDM_POWER_NET  $vbp }
    if {[sizeof_collection $vbn] > 0} { connect_pg_net -net $NDM_GROUND_NET $vbn }

    route_eco
}

# Celdas en las salidas de los puntos de las rutas de setup críticas
proc eco_setup_cells {scenarios target} {
    global ECO_SETUP_NWORST
    set cells [dict create]
    foreach_in_collection path [get_timing_paths \
        -delay_type max \
        -scenarios [get_scenarios $scenarios] \
        -slack_lesser_than $target \
        -max_paths 500 \
        -nworst $ECO_SETUP_NWORST] {
        foreach_in_collection pt [get_attribute $path points] {
            set obj [get_attribute $pt object]
            if {[get_attribute $obj object_class] ne "pin"} continue
            if {[get_attribute $obj direction] ne "out"} continue
            dict set cells [get_object_name [get_cells -of_objects $obj]] [get_object_name $obj]
        }
    }
    return $cells
}

proc eco_worst_setup {scenarios} {
    set path [get_timing_paths -delay_type max -scenarios [get_scenarios $scenarios] -max_paths 1]
    return [get_attribute $path slack]
}

set eco_rpt [open $ECO_SETUP_RPT w]
set eco_changed 0

update_timing
eco_setup_snapshot before

if {[catch {
    update_timing
    puts $eco_rpt "Peor slack de setup antes: [eco_worst_setup $ECO_SETUP_SCENARIOS]"

    set vt_done 0
    foreach pass [concat [lrepeat $ECO_SETUP_VT_ITERS vt] size] {
        if {$pass eq "vt" && $vt_done} continue
        set cells [eco_setup_cells $ECO_SETUP_SCENARIOS $ECO_SETUP_TARGET_NS]
        puts $eco_rpt "Pasada $pass: [dict size $cells] celdas en rutas con slack < $ECO_SETUP_TARGET_NS"
        if {[dict size $cells] == 0} break

        set n 0
        dict for {cell out_pin} $cells {
            set ref [get_attribute [get_cells $cell] ref_name]
            set new ""
            if {$pass eq "vt"} {
                if {[regexp {^SAED(SHT|HVT)05_(.*)$} $ref -> vt rest]} {
                    set new SAEDRVT05_$rest
                }
            } elseif {[regexp {_X(1|2)_} $ref -> drive]} {
                set fanout [sizeof_collection [get_flat_pins -quiet \
                    -of_objects [get_flat_nets -of_objects [get_pins $out_pin]] \
                    -filter "direction == in"]]
                if {$fanout >= $ECO_SETUP_FANOUT} {
                    set next_drive [expr {$drive * 2}]
                    regsub {_X[12]_} $ref "_X${next_drive}_" new
                    puts $eco_rpt "  candidato $ref -> $new fanout=$fanout $cell"
                }
            }
            if {$new eq ""} continue

            # Conservar la referencia de libreria exacta para poder restaurarla.
            set old_lib [get_lib_cells -of_objects [get_cells $cell]]
            if {$pass eq "size"} {
                set before [eco_worst_setup $ECO_SETUP_SCENARIOS]
            }
            if {[sizeof_collection [get_lib_cells -quiet */$new]] == 0} {
                puts $eco_rpt "  omitido  $ref -> $new no existe  $cell"
            } elseif {[catch {size_cell [get_cells $cell] [index_collection [get_lib_cells */$new] 0]} err]} {
                puts $eco_rpt "  omitido  $ref -> $new ($err)  $cell"
            } else {
                if {$pass eq "size"} {
                    eco_finish
                    update_timing
                    set after [eco_worst_setup $ECO_SETUP_SCENARIOS]
                    puts $eco_rpt "  prueba $ref -> $new setup antes=$before despues=$after $cell"
                    if {$after <= $before + 0.000001} {
                        size_cell [get_cells $cell] [index_collection $old_lib 0]
                        eco_finish
                        update_timing
                        puts $eco_rpt "  restaurado $ref setup=[eco_worst_setup $ECO_SETUP_SCENARIOS] $cell"
                        continue
                    }
                }
                puts $eco_rpt "  cambiado $ref -> $new  $cell"
                incr n
                if {$pass eq "size" && $after >= $ECO_SETUP_TARGET_NS} break
            }
        }

        # Sin cambios de Vt, otra pasada vería las mismas rutas
        if {$pass eq "vt" && $n == 0} { set vt_done 1 }

        if {$n > 0} {
            incr eco_changed $n
            if {$pass eq "vt"} {
                eco_finish
                update_timing
            }
        }
        puts $eco_rpt "Peor slack de setup después de $pass: [eco_worst_setup $ECO_SETUP_SCENARIOS]"
    }

    puts $eco_rpt "Celdas cambiadas: $eco_changed"
} eco_msg]} {
    puts $eco_rpt "ERROR: $eco_msg"
    puts "CI_WARNING: ECO de setup falló: $eco_msg"
}

close $eco_rpt

update_timing
eco_setup_snapshot after

##########################################################################################
# ECO DE HOLD
#
# Evidencia: después de route_opt quedan violaciones de hold pequeñas
# (<= 0.03 ns) en func_fast y func_tt, sobre todo registros con habilitación
# de carga cuya salida vuelve a su propia D por un MUX2.
#
# Por cada pin D o puerto de salida que viola hold y tiene margen de setup
# suficiente, se inserta una celda de retardo antes del endpoint; luego se
# legaliza, se reconecta PG y se rutea en modo ECO. Se repite una pasada por
# celda de ECO_HOLD_CELLS para lo que siga violando (a 3.9 ns, con el ECO de
# setup iterativo, quedaban 2 reg2out y 1 pin interno tras dos pasadas).
##########################################################################################

set ECO_HOLD_SCENARIOS  {func_fast func_tt func_slow}
set ECO_SETUP_MARGIN_NS 0.15
set ECO_HOLD_CELLS      {SAEDSHT05_DELL_25_FA SAEDHVT05_BUF_X1_FA SAEDHVT05_BUF_X1_FA}
set ECO_HOLD_RPT        ${REPORTS_DIR}/${DESIGN_NAME}.eco_hold.rpt

# Experimento (pedido del profesor): buffer en las salidas O[n] de las SRAM
# que violan hold, una sola vez por pin. El chequeo es CE -> O dentro de la
# macro, así que se espera que el slack no cambie (what-if C, entrada 27).
set ECO_HOLD_MACRO_BUFFER 0
set ECO_HOLD_MACRO_CELL   SAEDHVT05_BUF_X1_FA

# Puerto o pin con ese nombre (los puertos no llevan jerarquía)
proc eco_endpoint {name} {
    set port [get_ports -quiet $name]
    if {[sizeof_collection $port] > 0} { return $port }
    return [get_pins $name]
}

# Pines y puertos de salida con violación de hold, con su peor slack
proc eco_hold_endpoints {scenarios} {
    set worst [dict create]
    foreach_in_collection path [get_timing_paths \
        -delay_type min \
        -scenarios [get_scenarios $scenarios] \
        -slack_lesser_than 0 \
        -max_paths 2000 \
        -nworst 1] {
        set ep [get_attribute $path endpoint]
        set class [get_attribute $ep object_class]
        if {$class eq "port"} {
            if {[get_attribute $ep direction] ne "out"} continue
        } elseif {$class ne "pin"} {
            continue
        }
        set name  [get_object_name $ep]
        set slack [get_attribute $path slack]
        if {![dict exists $worst $name] || $slack < [dict get $worst $name]} {
            dict set worst $name $slack
        }
    }
    return $worst
}

proc eco_setup_slack {pin_name scenarios} {
    set slack ""
    foreach_in_collection path [get_timing_paths \
        -delay_type max \
        -scenarios [get_scenarios $scenarios] \
        -to [eco_endpoint $pin_name] \
        -max_paths 1] {
        set s [get_attribute $path slack]
        if {$slack eq "" || $s < $slack} { set slack $s }
    }
    return $slack
}

set eco_rpt [open $ECO_HOLD_RPT w]
set eco_total 0
set macro_done [dict create]

if {$ECO_HOLD_ENABLE} {
if {[catch {
    foreach lib_cell_name $ECO_HOLD_CELLS {

        update_timing
        set endpoints [eco_hold_endpoints $ECO_HOLD_SCENARIOS]
        set lib_cell [index_collection [get_lib_cells */$lib_cell_name] 0]

        puts $eco_rpt "Pasada con $lib_cell_name: [dict size $endpoints] pines con violación de hold"

        set pins  {}
        set ports {}
        set macro_pins {}
        dict for {pin hold_slack} $endpoints {
            set ep [eco_endpoint $pin]
            set is_port [expr {[get_attribute $ep object_class] eq "port"}]
            set setup_slack [eco_setup_slack $pin $ECO_HOLD_SCENARIOS]
            if {!$is_port && [get_attribute [get_cells -of_objects $ep] is_hard_macro] eq "true"} {
                if {!$ECO_HOLD_MACRO_BUFFER} {
                    set action "omitido (macro)"
                } elseif {[dict exists $macro_done $pin]} {
                    set action "macro (ya tiene buffer)"
                } else {
                    set action "buffer (macro)"
                    lappend macro_pins $pin
                    dict set macro_done $pin $hold_slack
                }
            } elseif {$setup_slack ne "" && $setup_slack < $ECO_SETUP_MARGIN_NS} {
                set action "omitido (setup)"
            } elseif {$is_port} {
                set action "buffer"
                lappend ports $pin
            } else {
                set action "buffer"
                lappend pins $pin
            }
            puts $eco_rpt [format "  %-8s hold %6.3f  setup %6s  %s" \
                $action $hold_slack $setup_slack $pin]
        }

        if {[llength $pins] + [llength $ports] + [llength $macro_pins] == 0} break

        if {[llength $pins] > 0} {
            insert_buffer [get_pins $pins] -lib_cell $lib_cell
            incr eco_total [llength $pins]
        }
        # En una salida, insert_buffer pone el buffer entre O y sus cargas
        if {[llength $macro_pins] > 0} {
            if {[catch {
                insert_buffer [get_pins $macro_pins] \
                    -lib_cell [index_collection [get_lib_cells */$ECO_HOLD_MACRO_CELL] 0]
            } err]} {
                puts $eco_rpt "  ERROR en macros: $err"
                puts "CI_WARNING: ECO de hold en macros falló: $err"
            } else {
                incr eco_total [llength $macro_pins]
            }
        }
        # Aparte, para que un fallo en los puertos no deshaga los pines
        if {[llength $ports] > 0} {
            if {[catch {insert_buffer [get_ports $ports] -lib_cell $lib_cell} err]} {
                puts $eco_rpt "  ERROR en puertos: $err"
                puts "CI_WARNING: ECO de hold en puertos falló: $err"
            } else {
                incr eco_total [llength $ports]
            }
        }
        eco_finish
    }

    update_timing
    set remaining [eco_hold_endpoints $ECO_HOLD_SCENARIOS]
    puts $eco_rpt "Buffers insertados: $eco_total"
    puts $eco_rpt "Pines que siguen violando hold: [dict size $remaining]"

    # Antes y después del buffer en cada salida de SRAM (ya ruteado)
    if {[dict size $macro_done] > 0} {
        puts $eco_rpt ""
        puts $eco_rpt "Salidas de SRAM con buffer: hold antes / después"
        dict for {pin before} $macro_done {
            set after "cumple"
            if {[dict exists $remaining $pin]} {
                set after [format "%.4f" [dict get $remaining $pin]]
            }
            puts $eco_rpt [format "  %8.4f  %8s  %s" $before $after $pin]
        }
    }
} eco_msg]} {
    puts $eco_rpt "ERROR: $eco_msg"
    puts "CI_WARNING: ECO de hold falló: $eco_msg"
}
} else {
    puts $eco_rpt "ECO manual de hold desactivado para aislar su efecto sobre los DRC."
    puts $eco_rpt "Buffers insertados: 0"
    puts "INFO: ECO manual de hold desactivado (ECO_HOLD_ENABLE=false)."
}

close $eco_rpt
