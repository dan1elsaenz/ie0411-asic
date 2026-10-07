###############################################################################
# IR DROP EN LA GUI PARA CI
#
# Corre ir_drop.tcl sobre el bloque abierto y guarda el reporte
# y las capturas de los mapas de IR drop para VDD y VSS.
###############################################################################

set WORK_DIR [pwd]
source scripts/common_setup.tcl

connect_pg_net -net $NDM_POWER_NET [get_pins -hierarchical "*/$NDM_POWER_PORT"]
connect_pg_net -net $NDM_GROUND_NET [get_pins -hierarchical "*/$NDM_GROUND_PORT"]

remove_scenarios {func_fast func_slow}

set ir_before [glob -nocomplain *]

redirect -file [file normalize ${out}/ir_drop.rpt] {
    source scripts/icc/ir_drop.tcl
}

set ir_new {}
foreach f [glob -nocomplain *] {
    if {$f ni $ir_before} { lappend ir_new $f }
}
if {[llength $ir_new] > 0} {
    set ir_kb [lindex [exec du -sk {*}$ir_new | awk {{s += $1} END {print s}}] 0]
    if {$ir_kb <= 51200} {
        file mkdir ${out}/ir_drop_files
        foreach f $ir_new { file copy -force $f ${out}/ir_drop_files/ }
    } else {
        puts "CI_WARNING: los archivos de analyze_power_plan pesan ${ir_kb} KB; no se copian: $ir_new"
    }
}

if {[catch {gui_get_map_list} ir_maps]} {
    puts "CI_WARNING: gui_get_map_list falló: $ir_maps"
    set ir_maps {}
}
redirect -file [file normalize ${out}/ir_drop_maps.txt] {
    puts [join $ir_maps \n]
    puts ""
    help -verbose gui_get_map_list
    help -verbose gui_show_map
    help *map*
}

set ir_rect {}
if {![catch {get_attribute [current_block] bbox} bb] && [llength $bb] == 2} {
    lassign $bb ll ur
    set mx [expr {0.03 * ([lindex $ur 0] - [lindex $ll 0])}]
    set my [expr {0.03 * ([lindex $ur 1] - [lindex $ll 1])}]
    set ir_rect [list \
        [list [expr {[lindex $ll 0] - $mx}] [expr {[lindex $ll 1] - $my}]] \
        [list [expr {[lindex $ur 0] + $mx}] [expr {[lindex $ur 1] + $my}]]]
}

set ir_top ""
if {[catch {gui_get_window_ids} ir_wins]} {
    puts "CI_WARNING: gui_get_window_ids falló: $ir_wins"
    set ir_wins {}
}
foreach w $ir_wins {
    if {[regexp -nocase {^(BlockWindow|top)} $w]} { set ir_top $w; break }
}
redirect -file [file normalize ${out}/ir_drop_ventanas.txt] {
    puts "Ventanas: $ir_wins"
    puts "Principal: $ir_top"
    puts ""
    help -verbose gui_get_window_ids
    help -verbose gui_write_window_image
    help -verbose gui_get_map
    help -verbose gui_get_mapbucket
    help -verbose gui_add_annotation
}

proc ir_capture {file} {
    global win ir_rect out count ir_count ir_top
    if {[llength $ir_rect] == 2} {
        gui_zoom -window $win -rect $ir_rect
    } else {
        gui_zoom -window $win -fit
    }
    gui_write_window_image -window $win -format png -file [file normalize ${out}/${file}]
    incr count
    incr ir_count
    if {$ir_top ne ""} {
        set gui_file [file rootname $file]_gui.png
        if {[catch {
            gui_write_window_image -window $ir_top -format png -file [file normalize ${out}/${gui_file}]
        } errorMsg]} {
            puts "CI_WARNING: no se pudo capturar la ventana principal $ir_top: $errorMsg"
        }
        set pal_file [file rootname $file]_escala.png
        if {[catch {
            gui_write_window_image -window $ir_top -palette right -format png \
                -file [file normalize ${out}/${pal_file}]
        } errorMsg]} {
            puts "CI_WARNING: no se pudo capturar la escala de $ir_top: $errorMsg"
        }
    }
}

proc ir_legend {m file} {
    global out
    if {[catch {
        redirect -file [file normalize ${out}/${file}] {
            gui_report_map -name $m -report_type histogram
            puts ""
            gui_report_map -name $m -report_type count
        }
    } errorMsg]} {
        puts "CI_WARNING: gui_report_map falló en $m: $errorMsg"
    }
}

set ir_count 0
foreach m $ir_maps {
    if {![regexp {^pna} $m]} { continue }
    regsub -all {[^A-Za-z0-9]+} [string tolower $m] _ name
    if {[catch {gui_show_map -map $m -show true} errorMsg]} {
        puts "CI_WARNING: no se pudo mostrar el mapa $m: $errorMsg"
        continue
    }

    set opts {}
    if {[catch {gui_get_map_option_list -map $m} opt_lines]} {
        puts "CI_WARNING: gui_get_map_option_list falló en $m: $opt_lines"
    } else {
        foreach line [split $opt_lines \n] {
            set o [lindex [split [string trim $line]] 0]
            if {$o ne "" && $o ni $opts} { lappend opts $o }
        }
    }
    set opt_vals [dict create]
    redirect -file [file normalize ${out}/10_ir_${name}_opciones.txt] {
        foreach o $opts {
            if {[catch {gui_get_map_option -map $m -option $o} v]} { set v "ERROR: $v" }
            dict set opt_vals $o $v
            puts "$o = $v"
        }
        puts ""
        help -verbose gui_get_map_option_list
        help -verbose gui_get_map_option
        help -verbose gui_set_map_option
        help -verbose gui_report_map
    }

    set net_opt [expr {"net" in $opts ? "net" : ""}]
    if {$net_opt eq ""} {
        puts "CI_WARNING: el mapa $m no tiene opción net; opciones: $opts"
        if {[catch {ir_capture 10_ir_${name}.png} errorMsg]} {
            puts "CI_WARNING: no se pudo capturar el mapa $m: $errorMsg"
        }
        ir_legend $m 10_ir_${name}_leyenda.txt
    } else {
        foreach net [list $NDM_POWER_NET $NDM_GROUND_NET] {
            if {[catch {
                gui_set_map_option -map $m -option $net_opt -value $net
                ir_capture 10_ir_${name}_${net}.png
            } errorMsg]} {
                puts "CI_WARNING: no se pudo capturar $m con $net_opt = $net: $errorMsg"
            }
            ir_legend $m 10_ir_${name}_${net}_leyenda.txt
        }
        catch {gui_set_map_option -map $m -option $net_opt -value [dict get $opt_vals $net_opt]}
    }
    catch {gui_show_map -map $m -show false}
}
if {$ir_count == 0} {
    puts "CI_WARNING: ningún mapa de IR drop en la GUI; los disponibles están en ir_drop_maps.txt"
}
