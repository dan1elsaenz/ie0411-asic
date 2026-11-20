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
# UTILIDADES DE REPORTE
#
# Formato de los reportes del ECO.
##########################################################################################

# Encabezado
proc eco_header {rpt title} {
    global DESIGN_NAME
    set line [string repeat * 40]
    puts $rpt $line
    puts $rpt "Report : $title"
    puts $rpt "Design : $DESIGN_NAME"
    puts $rpt "Date   : [clock format [clock seconds]]"
    puts $rpt $line
    puts $rpt ""
}

# Nombre de la celda para la tabla
proc eco_short_name {lib_cell_name} {
    regsub {^SAED[A-Z]+05_} $lib_cell_name {} name
    regsub {_F[AB]$} $name {} name
    return $name
}

# Formato de las filas de la tabla de hold: una columna por celda
proc eco_hold_fmt {} {
    global ECO_HOLD_CELLS
    return "%-8s %8s[string repeat { %10s} [llength [dict keys $ECO_HOLD_CELLS]]] %6s %6s %8s %10s"
}

# Resumen final de setup y hold
proc eco_qor {rpt} {
    set setup [eco_violations max]
    set hold  [eco_violations min]

    # Las rutas internas se cuentan; el resto se lista
    set n_internal 0
    set others     {}
    dict for {name info} $hold {
        lassign $info slack internal
        if {$internal} {
            incr n_internal
        } else {
            lappend others $name $slack
        }
    }

    set line [string repeat - 48]
    puts $rpt "Timing final"
    puts $rpt $line
    puts $rpt [format "%-36s %11.4f" "Setup WNS:"              [eco_worst_slack max]]
    puts $rpt [format "%-36s %11d"   "Setup endpoints violando:" [dict size $setup]]
    puts $rpt [format "%-36s %11.4f" "Hold WNS:"               [eco_worst_slack min]]
    puts $rpt [format "%-36s %11d"   "Hold endpoints violando:"  [dict size $hold]]
    puts $rpt [format "%-36s %11d"   "  Rutas internas:"       $n_internal]
    foreach {name slack} $others {
        set setup_slack [eco_setup_slack [eco_endpoint $name]]
        set note [expr {$setup_slack eq "" ? "" : [format "  setup %.4f" $setup_slack]}]
        puts $rpt [format "%-36s %11.4f%s" "  $name" $slack $note]
    }
    puts $rpt $line
}


##########################################################################################
# UTILIDADES DE ECO
##########################################################################################

# Legaliza, reconecta PG y hace routing de las celdas nuevas
proc eco_finish {} {
    global NDM_POWER_NET NDM_GROUND_NET NDM_POWER_PORT NDM_GROUND_PORT
    global NDM_NWELL_BIAS_PORT NDM_PWELL_BIAS_PORT

    # Acomoda las celdas nuevas en filas legales
    legalize_placement -incremental

    # Conecta VDD, VSS y bias
    connect_pg_net -net $NDM_POWER_NET  [get_pins -hierarchical "*/$NDM_POWER_PORT"]
    connect_pg_net -net $NDM_GROUND_NET [get_pins -hierarchical "*/$NDM_GROUND_PORT"]
    set vbp [get_pins -quiet -hierarchical "*/$NDM_NWELL_BIAS_PORT"]
    set vbn [get_pins -quiet -hierarchical "*/$NDM_PWELL_BIAS_PORT"]
    if {[sizeof_collection $vbp] > 0} { connect_pg_net -net $NDM_POWER_NET  $vbp }
    if {[sizeof_collection $vbn] > 0} { connect_pg_net -net $NDM_GROUND_NET $vbn }

    # Routing de lo modificado
    route_eco
}

# Peor slack del diseño (max o min)
proc eco_worst_slack {delay_type} {
    global ECO_SCENARIOS
    set path [get_timing_paths -delay_type $delay_type \
        -scenarios [get_scenarios $ECO_SCENARIOS] -max_paths 1]
    return [get_attribute $path slack]
}

# Puerto o pin con ese nombre
proc eco_endpoint {name} {
    # Los puertos no llevan jerarquía
    set port [get_ports -quiet $name]
    if {[sizeof_collection $port] > 0} { return $port }
    return [get_pins $name]
}

# Endpoint (pin o puerto de salida) -> {peor slack, ruta interna}, de los que violan
proc eco_violations {delay_type} {
    global ECO_SCENARIOS
    set worst [dict create]
    foreach_in_collection path [get_timing_paths \
        -delay_type $delay_type \
        -scenarios [get_scenarios $ECO_SCENARIOS] \
        -slack_lesser_than 0 \
        -max_paths 2000 \
        -nworst 1] {
        # Pin o puerto donde termina la ruta
        set ep [get_attribute $path endpoint]
        set class [get_attribute $ep object_class]
        # Filtrar puertos de salida
        if {$class eq "port" && [get_attribute $ep direction] ne "out"} continue
        if {$class ne "port" && $class ne "pin"} continue

        set name  [get_object_name $ep]
        set slack [get_attribute $path slack]
        # Peor slack entre escenarios
        if {![dict exists $worst $name] || $slack < [lindex [dict get $worst $name] 0]} {
            dict set worst $name [list $slack [eco_path_internal $path]]
        }
    }
    return $worst
}

# Ruta sin net donde insertar celdas
proc eco_path_internal {path} {
    set internal 1
    set first    1
    foreach_in_collection pt [get_attribute $path points] {
        set obj [get_attribute $pt object]
        # El inicio no cuenta
        if {$first} { set first 0; continue }
        # Llegar a un puerto o a una entrada exige pasar por un net
        if {[get_attribute $obj object_class] eq "port" || [get_attribute $obj direction] ne "out"} {
            set internal 0
            break
        }
    }
    return $internal
}

# -----------------------------------------------------------------------------
# Setup
# -----------------------------------------------------------------------------

# Celda -> pin de salida, para las celdas de las rutas de setup críticas
proc eco_setup_cells {} {
    global ECO_SCENARIOS ECO_SETUP_TARGET_NS ECO_SETUP_NWORST
    set cells [dict create]
    foreach_in_collection path [get_timing_paths \
        -delay_type max \
        -scenarios [get_scenarios $ECO_SCENARIOS] \
        -slack_lesser_than $ECO_SETUP_TARGET_NS \
        -max_paths 500 \
        -nworst $ECO_SETUP_NWORST] {
        # Recorre la ruta punto por punto
        foreach_in_collection pt [get_attribute $path points] {
            set obj [get_attribute $pt object]
            # Descarta puertos
            if {[get_attribute $obj object_class] ne "pin"} continue
            # Seleccionar pines de salida
            if {[get_attribute $obj direction] ne "out"} continue
            # Celda -> pin de salida
            dict set cells [get_object_name [get_cells -of_objects $obj]] [get_object_name $obj]
        }
    }
    return $cells
}

# Variante más rápida de la celda para el tipo de pasada (vt o size), o ""
proc eco_setup_variant {kind ref out_pin} {
    global ECO_SETUP_FANOUT
    if {$kind eq "vt"} {
        # SHT o HVT pasa a RVT
        if {[regexp {^SAED(SHT|HVT)05_(.*)$} $ref -> vt rest]} { return SAEDRVT05_$rest }
        return ""
    }
    # $kind eq size
    # Solo celdas X1
    if {![string match *_X1_* $ref]} { return "" }
    # Entradas que maneja la salida
    set fanout [sizeof_collection [get_flat_pins -quiet \
        -of_objects [get_flat_nets -of_objects [get_pins $out_pin]] \
        -filter "direction == in"]]
    if {$fanout < $ECO_SETUP_FANOUT} { return "" }
    # X1 pasa a X2
    regsub {_X1_} $ref {_X2_} new
    return $new
}

# Pasada de setup (vt o size): escribe su fila y devuelve cuántas celdas cambió
proc eco_setup_pass {kind label rpt omitted_var} {
    upvar 1 $omitted_var omitted
    set cells [eco_setup_cells]

    set n 0
    set n_omit 0
    dict for {cell out_pin} $cells {
        set ref [get_attribute [get_cells $cell] ref_name]
        set new [eco_setup_variant $kind $ref $out_pin]
        if {$new eq ""} continue

        # La variante debe existir; size_cell conserva el lugar
        set lib_cell [get_lib_cells -quiet */$new]
        if {[sizeof_collection $lib_cell] == 0} {
            lappend omitted [format "%-24s -> %-24s no existe  %s" $ref $new $cell]
            incr n_omit
        } elseif {[catch {size_cell [get_cells $cell] [index_collection $lib_cell 0]} err]} {
            lappend omitted [format "%-24s -> %-24s %s  %s" $ref $new $err $cell]
            incr n_omit
        } else {
            incr n
        }
    }

    # Rutea y recalcula solo si hubo cambios
    if {$n > 0} {
        eco_finish
        update_timing
    }
    puts $rpt [format "%-8s %10d %10d %10d %10.4f" \
        $label [dict size $cells] $n $n_omit [eco_worst_slack max]]
    return $n
}

# Pasadas de Vt y tamaño
proc eco_setup_run {rpt title} {
    global ECO_SETUP_VT_ITERS
    update_timing
    puts $rpt $title
    set line [string repeat - 52]
    puts $rpt [format "%-8s %10s %10s %10s %10s" Pasada Críticas Cambiadas Omitidas WNS]
    puts $rpt $line
    puts $rpt [format "%-8s %10s %10s %10s %10.4f" inicial - - - [eco_worst_slack max]]

    set total   0
    set omitted {}
    for {set i 1} {$i <= $ECO_SETUP_VT_ITERS} {incr i} {
        set n [eco_setup_pass vt "vt $i" $rpt omitted]
        incr total $n
        # Sin cambios -> termina
        if {$n == 0} break
    }
    incr total [eco_setup_pass size size $rpt omitted]

    puts $rpt $line
    puts $rpt [format "%-8s %10s %10d %10d" Total "" $total [llength $omitted]]
    puts $rpt ""

    # Detalle solo de las celdas que no se pudieron cambiar
    if {[llength $omitted] > 0} {
        puts $rpt "Celdas omitidas"
        foreach entry $omitted { puts $rpt "  $entry" }
        puts $rpt ""
    }
}

# -----------------------------------------------------------------------------
# Hold
# -----------------------------------------------------------------------------

# Peor slack de setup hacia el endpoint, o ""
proc eco_setup_slack {ep} {
    global ECO_SCENARIOS
    set slack ""
    foreach_in_collection path [get_timing_paths -delay_type max \
        -scenarios [get_scenarios $ECO_SCENARIOS] -to $ep -max_paths 1] {
        set s [get_attribute $path slack]
        # Peor caso entre escenarios
        if {$slack eq "" || $s < $slack} { set slack $s }
    }
    return $slack
}

# Celda de mayor retardo que cabe en el margen de setup, o ""
proc eco_hold_cell {setup_slack} {
    global ECO_HOLD_CELLS
    foreach {cell margin} $ECO_HOLD_CELLS {
        # Sin rutas de setup -> cualquier celda cabe
        if {$setup_slack eq "" || $setup_slack >= $margin} { return $cell }
    }
    return ""
}

# Endpoints que violan hold fuera de rutas internas
proc eco_hold_pending {} {
    set n 0
    dict for {name info} [eco_violations min] {
        if {![lindex $info 1]} { incr n }
    }
    return $n
}

# Celdas de la peor ruta de hold con variante más lenta, desde el endpoint
# hacia atrás: lista de {celda ref variante}
proc eco_hold_targets {ep} {
    global ECO_SCENARIOS
    set path [get_timing_paths -delay_type min \
        -scenarios [get_scenarios $ECO_SCENARIOS] -to $ep -max_paths 1]

    # Pines de salida de la ruta, del inicio al endpoint
    set out_pins {}
    foreach_in_collection pt [get_attribute $path points] {
        set obj [get_attribute $pt object]
        if {[get_attribute $obj object_class] ne "pin"} continue
        if {[get_attribute $obj direction] ne "out"} continue
        lappend out_pins $obj
    }

    # Recorre desde el endpoint hacia atrás
    set targets {}
    foreach pin [lreverse $out_pins] {
        set cell [get_object_name [get_cells -of_objects $pin]]
        set ref  [get_attribute [get_cells $cell] ref_name]
        set new  [eco_hold_variant $ref]
        # La variante debe existir
        if {$new ne "" && [sizeof_collection [get_lib_cells -quiet */$new]] > 0} {
            lappend targets [list $cell $ref $new]
        }
    }
    return $targets
}

# Variante más lenta de la celda, o ""
proc eco_hold_variant {ref} {
    # RVT pasa a HVT y HVT a SHT
    if {[regexp {^SAEDRVT05_(.*)$} $ref -> rest]} { return SAEDHVT05_$rest }
    if {[regexp {^SAEDHVT05_(.*)$} $ref -> rest]} { return SAEDSHT05_$rest }
    return ""
}

# Inserta la celda antes de cada endpoint, devuelve cuántas insertó
proc eco_hold_insert {objs lib_cell_name errors_var} {
    upvar 1 $errors_var errors
    set lib_cell [index_collection [get_lib_cells */$lib_cell_name] 0]
    # La celda queda justo antes del endpoint
    if {[catch {insert_buffer $objs -lib_cell $lib_cell} err]} {
        lappend errors "$lib_cell_name: $err"
        puts "CI_WARNING: ECO de hold falló al insertar $lib_cell_name: $err"
        return 0
    }
    return [sizeof_collection $objs]
}

# Pasada de hold: escribe su fila y devuelve celda -> cuántas insertó
proc eco_hold_pass {label rpt errors_var} {
    global ECO_HOLD_CELLS
    upvar 1 $errors_var errors
    # Violaciones con lo insertado hasta ahora
    update_timing
    set endpoints [eco_violations min]

    # Pendientes de insertar
    set todo       [dict create]
    set n_internal 0
    set n_setup    0
    dict for {name info} $endpoints {
        set ep [eco_endpoint $name]
        # Sin net en la ruta
        if {[lindex $info 1]} {
            incr n_internal
            continue
        }
        # Celda según el margen de setup
        set cell [eco_hold_cell [eco_setup_slack $ep]]
        if {$cell eq ""} {
            incr n_setup
            continue
        }
        # Agrupa por celda y tipo
        dict lappend todo "$cell [get_attribute $ep object_class]" $name
    }

    # Una inserción por grupo
    set counts [dict create]
    foreach cell [dict keys $ECO_HOLD_CELLS] { dict set counts $cell 0 }
    dict for {key names} $todo {
        lassign $key cell class
        if {$class eq "port"} {
            set objs [get_ports $names]
        } else {
            set objs [get_pins $names]
        }
        dict incr counts $cell [eco_hold_insert $objs $cell errors]
    }

    # Legaliza y hace routing si hubo inserciones
    if {[tcl::mathop::+ {*}[dict values $counts]] > 0} { eco_finish }

    puts $rpt [format [eco_hold_fmt] $label [dict size $endpoints] \
        {*}[dict values $counts] - - $n_internal $n_setup]
    return $counts
}

# Pasada de Vt: endpoints sin margen para insertar; devuelve {cambiadas revertidas}
proc eco_hold_vt_pass {label rpt errors_var blocked_var} {
    global ECO_HOLD_CELLS
    upvar 1 $errors_var errors
    upvar 1 $blocked_var blocked
    update_timing
    set endpoints [eco_violations min]

    set done       [dict create]
    set n          0
    set n_revert   0
    set n_internal 0
    set n_omit     0
    dict for {name info} $endpoints {
        # Sin net en la ruta
        if {[lindex $info 1]} {
            incr n_internal
            continue
        }
        # Con margen lo resuelve la inserción
        set ep [eco_endpoint $name]
        if {[eco_hold_cell [eco_setup_slack $ep]] ne ""} continue

        # Prueba desde el endpoint hacia atrás hasta que un cambio se mantenga
        set changed 0
        foreach target [eco_hold_targets $ep] {
            lassign $target cell ref new
            # Revertida antes: rompe setup
            if {[dict exists $blocked $cell]} continue
            # Ya cambiada en esta pasada por otro endpoint
            if {[dict exists $done $cell]} {
                set changed 1
                break
            }
            dict set done $cell 1

            set wns [eco_worst_slack max]
            set lib_cell [index_collection [get_lib_cells */$new] 0]
            if {[catch {size_cell [get_cells $cell] $lib_cell} err]} {
                lappend errors "$new: $err"
                continue
            }
            # La celda tiene otras cargas: se verifica el setup de todo el diseño
            update_timing
            set wns_new [eco_worst_slack max]
            if {$wns_new < 0 && $wns_new < $wns} {
                size_cell [get_cells $cell] [index_collection [get_lib_cells */$ref] 0]
                dict set blocked $cell 1
                incr n_revert
                continue
            }
            incr n
            set changed 1
            break
        }
        if {!$changed} { incr n_omit }
    }

    # Rutea solo si hubo cambios
    if {$n > 0} { eco_finish }

    set dashes [lrepeat [llength [dict keys $ECO_HOLD_CELLS]] -]
    puts $rpt [format [eco_hold_fmt] $label [dict size $endpoints] \
        {*}$dashes $n $n_revert $n_internal $n_omit]
    return [list $n $n_revert]
}

# Pasadas de inserción y luego de Vt, cada una hasta que no haya cambios
proc eco_hold_run {rpt title} {
    global ECO_HOLD_CELLS ECO_HOLD_PASSES ECO_HOLD_VT_ITERS
    set cells [dict keys $ECO_HOLD_CELLS]
    set line  [string repeat - [expr {51 + 11 * [llength $cells]}]]
    set labels {}
    foreach cell $cells { lappend labels [eco_short_name $cell] }

    puts $rpt $title
    puts $rpt [format [eco_hold_fmt] Pasada Violan {*}$labels Vt Revert Internas {Sin margen}]
    puts $rpt $line

    set totals [dict create]
    foreach cell $cells { dict set totals $cell 0 }
    set errors {}
    for {set i 1} {$i <= $ECO_HOLD_PASSES} {incr i} {
        set counts [eco_hold_pass $i $rpt errors]
        dict for {cell n} $counts { dict incr totals $cell $n }
        # Nada insertado -> termina
        if {[tcl::mathop::+ {*}[dict values $counts]] == 0} break
    }

    set n_vt     0
    set n_revert 0
    # Celdas revertidas: no se vuelven a intentar en las pasadas siguientes
    set blocked  [dict create]
    for {set i 1} {$i <= $ECO_HOLD_VT_ITERS} {incr i} {
        lassign [eco_hold_vt_pass "vt $i" $rpt errors blocked] n r
        incr n_vt     $n
        incr n_revert $r
        # Sin cambios -> termina
        if {$n == 0} break
    }

    puts $rpt $line
    puts $rpt [format [eco_hold_fmt] Total "" {*}[dict values $totals] $n_vt $n_revert "" ""]
    puts $rpt ""

    # Detalle de las inserciones que fallaron
    if {[llength $errors] > 0} {
        puts $rpt "Errores"
        foreach entry $errors { puts $rpt "  $entry" }
        puts $rpt ""
    }
}

# -----------------------------------------------------------------------------
# Ajuste fino de setup
# -----------------------------------------------------------------------------

# Un tamaño más (X1 -> X2 -> X4), o ""
proc eco_fine_variant {ref} {
    if {[regsub {_X1_} $ref {_X2_} new]} { return $new }
    if {[regsub {_X2_} $ref {_X4_} new]} { return $new }
    return ""
}

# Celdas de la peor ruta de setup con un tamaño más, de mayor a menor
# retardo: lista de {celda ref variante}
proc eco_fine_targets {} {
    global ECO_SCENARIOS
    set path [get_timing_paths -delay_type max \
        -scenarios [get_scenarios $ECO_SCENARIOS] -max_paths 1]
    set found {}
    set prev  ""
    foreach_in_collection pt [get_attribute $path points] {
        set obj     [get_attribute $pt object]
        set arrival [get_attribute $pt arrival]
        # En una salida, la diferencia con el punto anterior es el retardo de la celda
        if {$prev ne "" && [get_attribute $obj object_class] eq "pin" \
                && [get_attribute $obj direction] eq "out"} {
            set cell [get_cells -of_objects $obj]
            set ref  [get_attribute $cell ref_name]
            set new  [eco_fine_variant $ref]
            if {$new ne "" && [sizeof_collection [get_lib_cells -quiet */$new]] > 0} {
                lappend found [list [get_object_name $cell] $ref $new [expr {$arrival - $prev}]]
            }
        }
        set prev $arrival
    }
    set targets {}
    foreach entry [lsort -real -decreasing -index 3 $found] {
        lappend targets [lrange $entry 0 2]
    }
    return $targets
}

# Agranda una celda a la vez de la peor ruta; la deja solo si mejora el WNS
# sin agregar violaciones de hold
proc eco_fine_run {rpt title} {
    global ECO_FINE_TRIES
    update_timing
    puts $rpt $title
    set line [string repeat - 64]
    puts $rpt [format "%-8s %-28s %10s %-10s %s" Intento Cambio WNS Estado Celda]
    puts $rpt $line
    puts $rpt [format "%-8s %-28s %10.4f" inicial - [eco_worst_slack max]]

    set tried  {}
    set n_keep 0
    for {set i 1} {$i <= $ECO_FINE_TRIES} {incr i} {
        set before [eco_worst_slack max]
        if {$before >= 0} break
        set hold_before [eco_hold_pending]

        # Primera celda de la ruta que no se ha probado
        set target ""
        foreach t [eco_fine_targets] {
            if {[lsearch -exact $tried [lindex $t 0]] < 0} { set target $t; break }
        }
        if {$target eq ""} break
        lassign $target cell ref new
        lappend tried $cell

        size_cell [get_cells $cell] [index_collection [get_lib_cells */$new] 0]
        eco_finish
        update_timing

        if {[eco_worst_slack max] > $before && [eco_hold_pending] <= $hold_before} {
            set state queda
            incr n_keep
        } else {
            # Vuelve al tamaño original
            size_cell [get_cells $cell] [index_collection [get_lib_cells */$ref] 0]
            eco_finish
            update_timing
            set state revertida
        }
        puts $rpt [format "%-8s %-28s %10.4f %-10s %s" $i \
            "[eco_short_name $ref] -> [eco_short_name $new]" [eco_worst_slack max] $state $cell]
    }

    puts $rpt $line
    puts $rpt [format "%-8s %-28s %10s %-10s" Total "$n_keep de [llength $tried]" "" ""]
    puts $rpt ""
}


##########################################################################################
# ECO DE TIMING
#
# Corrige las violaciones que quedan después de route_opt, en cinco etapas:
#
#   1. Setup: Las celdas de las rutas con slack < ECO_SETUP_TARGET_NS pasan a
#      una variante más rápida. Primero el Vt (a RVT), que se repite hasta
#      ECO_SETUP_VT_ITERS veces porque al acelerar la peor ruta de un endpoint
#      queda la siguiente; luego el tamaño (X1 -> X2) de las celdas con
#      fanout >= ECO_SETUP_FANOUT.
#
#   2. Hold: En cada pin o puerto de salida que viola se inserta una celda
#      antes del endpoint. La celda es la de mayor retardo de ECO_HOLD_CELLS
#      cuyo margen de setup mínimo cabe en el del endpoint. Se repite hasta
#      ECO_HOLD_PASSES veces sobre lo que siga violando. Los endpoints sin
#      margen para ninguna celda pasan a un Vt más lento (RVT -> HVT -> SHT)
#      una celda de su ruta de hold, probando desde el endpoint hacia atrás.
#      Si el cambio deja setup negativo se revierte, la celda queda bloqueada
#      y se prueba la anterior, hasta llegar al tramo que solo usa la ruta de
#      hold. Se repite hasta ECO_HOLD_VT_ITERS veces porque cuando una celda
#      llega a SHT el siguiente cambio es en la anterior de la ruta.
#      Se omiten las rutas sin ningún net, como CE -> O dentro de una SRAM:
#      no hay dónde insertar.
#
#   3. Setup tras hold: Si las celdas de hold dejaron setup negativo, se
#      repite la etapa 1.
#
#   4. Hold tras setup: Si queda hold negativo fuera de rutas internas, por
#      ejemplo por el cambio a RVT, se repite la etapa 2.
#
#   5. Ajuste fino de setup: Si sigue habiendo setup negativo, se agranda una
#      celda de la peor ruta (X1 -> X2 -> X4), empezando por la de mayor
#      retardo. Queda solo si mejora el WNS sin agregar endpoints de hold que
#      violan; si no, se revierte y se prueba la siguiente. Hasta
#      ECO_FINE_TRIES intentos o hasta que el setup cierre.
#
# Funciones de cada etapa:
#
#   Setup  eco_setup_run
#            -> eco_setup_pass         Una por pasada (vt o size)
#              -> eco_setup_cells      Celdas de las rutas críticas
#              -> eco_setup_variant    Variante más rápida de cada una
#              -> size_cell            Cambio de celda
#              -> eco_finish           Legaliza, PG y routing
#
#   Hold   eco_hold_run
#            -> eco_hold_pass          Una por pasada
#              -> eco_violations       Endpoints que violan
#                -> eco_path_internal  Marca las rutas sin net
#              -> eco_setup_slack      Margen de setup del endpoint
#              -> eco_hold_cell        Celda que cabe en ese margen
#              -> eco_hold_insert      insert_buffer antes de cada endpoint
#              -> eco_finish           Legaliza, PG y routing
#            -> eco_hold_vt_pass       Una por pasada, para endpoints sin margen
#              -> eco_violations       Endpoints que violan
#              -> eco_hold_targets     Celdas con variante, desde el endpoint
#              -> eco_hold_variant     Variante más lenta
#              -> size_cell            Cambio de celda, revertido si rompe setup
#              -> eco_finish           Legaliza, PG y routing
#
#   Fino   eco_fine_run                Un intento por celda
#            -> eco_fine_targets       Celdas de la peor ruta, de mayor a menor retardo
#              -> eco_fine_variant     Un tamaño más
#            -> size_cell              Cambio de celda, revertido si no mejora
#            -> eco_finish             Legaliza, PG y routing
#
##########################################################################################

set ECO_SCENARIOS       {func_slow func_tt func_fast}

set ECO_SETUP_TARGET_NS 0.01
set ECO_SETUP_NWORST    5
set ECO_SETUP_VT_ITERS  4
set ECO_SETUP_FANOUT    8

# Celda y margen de setup mínimo para usarla (de mayor a menor retardo)
set ECO_HOLD_CELLS {
    SAEDSHT05_DELL_25_FA 0.15
}
set ECO_HOLD_PASSES     3
set ECO_HOLD_VT_ITERS   4

set ECO_FINE_TRIES      6

set ECO_RPT             ${REPORTS_DIR}/${DESIGN_NAME}.eco.rpt

set eco_rpt [open $ECO_RPT w]
eco_header $eco_rpt "ECO de timing"


# -----------------------------------------------------------------------------
# 1. Setup
# -----------------------------------------------------------------------------

if {[catch {eco_setup_run $eco_rpt Setup} eco_msg]} {
    puts $eco_rpt "ERROR: $eco_msg"
    puts "CI_WARNING: ECO de setup falló: $eco_msg"
}


# -----------------------------------------------------------------------------
# 2. Hold
# -----------------------------------------------------------------------------

if {[catch {eco_hold_run $eco_rpt Hold} eco_msg]} {
    puts $eco_rpt "ERROR: $eco_msg"
    puts "CI_WARNING: ECO de hold falló: $eco_msg"
}


# -----------------------------------------------------------------------------
# 3. Setup tras hold
# -----------------------------------------------------------------------------

# Solo si las celdas de hold dejaron setup negativo
if {[catch {
    update_timing
    if {[eco_worst_slack max] < 0} { eco_setup_run $eco_rpt "Setup tras hold" }
} eco_msg]} {
    puts $eco_rpt "ERROR: $eco_msg"
    puts "CI_WARNING: ECO de setup tras hold falló: $eco_msg"
}


# -----------------------------------------------------------------------------
# 4. Hold tras setup
# -----------------------------------------------------------------------------

# Solo si queda hold negativo fuera de rutas internas
if {[catch {
    update_timing
    if {[eco_hold_pending] > 0} { eco_hold_run $eco_rpt "Hold tras setup" }
} eco_msg]} {
    puts $eco_rpt "ERROR: $eco_msg"
    puts "CI_WARNING: ECO de hold tras setup falló: $eco_msg"
}


# -----------------------------------------------------------------------------
# 5. Ajuste fino de setup
# -----------------------------------------------------------------------------

# Solo si sigue habiendo setup negativo
if {[catch {
    update_timing
    if {[eco_worst_slack max] < 0} { eco_fine_run $eco_rpt "Ajuste fino de setup" }
} eco_msg]} {
    puts $eco_rpt "ERROR: $eco_msg"
    puts "CI_WARNING: ajuste fino de setup falló: $eco_msg"
}


# -----------------------------------------------------------------------------
# Estado final
# -----------------------------------------------------------------------------

if {[catch {
    update_timing
    eco_qor $eco_rpt
} eco_msg]} {
    puts $eco_rpt "ERROR: $eco_msg"
    puts "CI_WARNING: resumen del ECO falló: $eco_msg"
}

close $eco_rpt


# -----------------------------------------------------------------------------
# Rutas de hold que violan
# -----------------------------------------------------------------------------

# Ruta completa de cada endpoint que viola hold, por escenario
if {[catch {
    redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.hold_violations.rpt {
        report_timing \
            -scenarios [get_scenarios $ECO_SCENARIOS] \
            -slack_lesser_than 0 \
            -max_paths 2000 \
            -nworst 1 \
            -capacitance \
            -transition_time \
            -input_pins \
            -nets \
            -delay min \
            -nosplit
    }
} eco_msg]} {
    puts "CI_WARNING: reporte de rutas de hold falló: $eco_msg"
}
