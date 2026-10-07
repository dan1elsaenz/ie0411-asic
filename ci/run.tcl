###############################################################################
# WRAPPER DE CI PARA DC / ICC2
#
# Ejecuta el script indicado en CI_FLOW_SCRIPT y termina con un código de salida,
# para que la herramienta no se quede en su prompt interactivo.
###############################################################################

if {![info exists ::env(CI_FLOW_SCRIPT)]} {
    puts "CI_ERROR: CI_FLOW_SCRIPT no está definido"
    exit 1
}

if {[catch {source $::env(CI_FLOW_SCRIPT)} errorMsg]} {
    puts "CI_ERROR: $errorMsg"
    exit 1
}

exit 0
