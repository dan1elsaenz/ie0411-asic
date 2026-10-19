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

set blocks {}
foreach b [get_blocks] {
    set name [lindex [split [get_object_name $b] :] end]
    regsub {\.design$} $name {} name
    if {[regexp "^$::env(DESIGN_NAME)_(\[0-9\])_(.+)\$" $name -> n step]} {
        lappend blocks [list $n $step $name]
    }
}

if {[llength $blocks] == 0} {
    puts "CI_ERROR: no hay bloques guardados en $lib"
    exit 1
}

start_gui

foreach entry [lsort -index 0 $blocks] {
    lassign $entry n step name

    if {[catch {
        open_block ${lib}:${name}
        set win [gui_get_current_window -types Layout -mru]
        gui_zoom -window $win -fit
        gui_write_window_image -window $win -format png \
            -file [file normalize ${out}/0${n}_${step}.png]
        close_block
    } errorMsg]} {
        puts "CI_WARNING: no se pudo capturar $name: $errorMsg"
    }
}

exit 0
