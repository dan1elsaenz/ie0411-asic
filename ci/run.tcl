###############################################################################
# WRAPPER DE CI PARA DC / ICC2
#
# Ejecuta el script del flujo indicado en CI_FLOW_SCRIPT y termina con
# un código de salida, para que la herramienta no se quede en su prompt
# interactivo.
#
# Uso (desde WORK/):
#   CI_FLOW_SCRIPT=scripts/dc/dc.tcl   dc_shell   -f ../ci/run.tcl
#   CI_FLOW_SCRIPT=scripts/icc/icc.tcl icc2_shell -f ../ci/run.tcl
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
