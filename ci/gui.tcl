###############################################################################
# CAPTURAS DEL LAYOUT PARA CI
#
# Abre cada bloque guardado por icc.tcl y guarda un PNG del layout.
#
# Uso (desde WORK/, con DISPLAY definido):
#   IMAGES_DIR=<dir> icc2_shell -gui -f ../ci/gui.tcl
###############################################################################

set lib ${::env(DESIGN_NAME)}_lib
set out $::env(IMAGES_DIR)

open_lib $lib

# Bloques guardados por icc.tcl (place termina en el 4, full en el 7)
set steps {
    1_imported 2_post_floorplan 3_post_powerplan 4_post_place
    5_post_cts 6_post_route 7_post_eco
}

start_gui

set count 0
foreach step $steps {
    set name $::env(DESIGN_NAME)_${step}

    if {[catch {open_block ${lib}:${name}}]} {
        puts "INFO: $name no existe en $lib; se omite"
        continue
    }
    set last $name

    if {[catch {
        set win [gui_get_current_window -types Layout -mru]
        gui_zoom -window $win -fit
        gui_write_window_image -window $win -format png \
            -file [file normalize ${out}/0${step}.png]
        incr count
    } errorMsg]} {
        puts "CI_WARNING: no se pudo capturar $name: $errorMsg"
    }
    close_block
}

# Rutas críticas: sobre el último bloque, resalta la peor ruta de setup (max)
# y de hold (min), y guarda la captura y el report_timing de cada una
set critical {
    max 08_critical_max yellow
    min 09_critical_min red
}

if {[info exists last]} {
    open_block ${lib}:${last}
    set win [gui_get_current_window -types Layout -mru]
    set rpt [file normalize ${out}/critical_paths.rpt]
    close [open $rpt w]

    set path_objs [dict create]
    set path_rect [dict create]

    foreach {type file color} $critical {
        if {[catch {
            set path [get_timing_paths -delay_type $type -max_paths 1]
            set objs [get_attribute [get_attribute $path points] object]
            set cells [get_cells -quiet -of_objects \
                [filter_collection $objs "object_class == pin"]]
            set nets [get_nets -quiet -of_objects $objs]

            set objs [add_to_collection $cells $nets]

            # Encuadre como la tecla f de la GUI: bbox de la ruta + 10% de margen
            set xs {}
            set ys {}
            foreach_in_collection obj $objs {
                foreach pt [get_attribute -quiet $obj bbox] {
                    lappend xs [lindex $pt 0]
                    lappend ys [lindex $pt 1]
                }
            }
            set xs [lsort -real $xs]
            set ys [lsort -real $ys]
            set mx [expr {0.1 * ([lindex $xs end] - [lindex $xs 0]) + 5}]
            set my [expr {0.1 * ([lindex $ys end] - [lindex $ys 0]) + 5}]

            dict set path_objs $type $objs
            dict set path_rect $type [list \
                [list [expr {[lindex $xs 0] - $mx}] [expr {[lindex $ys 0] - $my}]] \
                [list [expr {[lindex $xs end] + $mx}] [expr {[lindex $ys end] + $my}]]]

            redirect -append -file $rpt {
                report_timing -delay_type $type -max_paths 1 \
                    -input_pins -nets -capacitance -significant_digits 4
            }
        } errorMsg]} {
            puts "CI_WARNING: no se pudo obtener la ruta crítica $type: $errorMsg"
        }
    }

    # Primero todas las vistas completas: después de un zoom con -rect, el
    # -fit ya no recentra la ventana y las capturas quedan descuadradas
    foreach view {full zoom} {
        foreach {type file color} $critical {
            if {![dict exists $path_objs $type]} continue
            if {[catch {
                gui_change_highlight -remove -all_colors
                gui_change_highlight -color $color -collection [dict get $path_objs $type]
                if {$view eq "full"} {
                    gui_zoom -window $win -fit
                    set png ${file}.png
                } else {
                    gui_zoom -window $win -rect [dict get $path_rect $type]
                    set png ${file}_zoom.png
                }
                gui_write_window_image -window $win -format png \
                    -file [file normalize ${out}/${png}]
                incr count
            } errorMsg]} {
                puts "CI_WARNING: no se pudo capturar la ruta crítica $type ($view): $errorMsg"
            }
        }
    }
    gui_change_highlight -remove -all_colors
    close_block
}

if {$count == 0} {
    puts "CI_ERROR: no se generó ninguna captura en $lib"
    exit 1
}

exit 0
