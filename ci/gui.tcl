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

if {$count == 0} {
    puts "CI_ERROR: no se generó ninguna captura en $lib"
    exit 1
}

exit 0
