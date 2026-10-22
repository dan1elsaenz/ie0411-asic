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

    foreach {type file color} $critical {
        if {[catch {
            set path [get_timing_paths -delay_type $type -max_paths 1]
            set objs [get_attribute [get_attribute $path points] object]
            set cells [get_cells -quiet -of_objects \
                [filter_collection $objs "object_class == pin"]]
            set nets [get_nets -quiet -of_objects $objs]

            gui_change_highlight -remove -all_colors
            gui_change_highlight -color $color -collection [add_to_collection $cells $nets]
            gui_zoom -window $win -fit
            gui_write_window_image -window $win -format png \
                -file [file normalize ${out}/${file}.png]
            incr count

            redirect -append -file $rpt {
                report_timing -delay_type $type -max_paths 1 \
                    -input_pins -nets -capacitance -significant_digits 4
            }
        } errorMsg]} {
            puts "CI_WARNING: no se pudo capturar la ruta crítica $type: $errorMsg"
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
