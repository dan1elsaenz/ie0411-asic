###############################################################################
# STAGE FULL PARA CI
#
# Ejecuta scripts/icc/icc.tcl completo y luego scripts/icc/ir_drop.tcl
#
# Uso (desde WORK/):
#   CI_FLOW_SCRIPT=../ci/full.tcl icc2_shell -f ../ci/run.tcl
###############################################################################

source scripts/icc/icc.tcl

remove_scenarios {func_fast func_slow}

if {[catch {
    redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.ir_drop.rpt {
        source scripts/icc/ir_drop.tcl
    }
} msg]} {
    puts "CI_WARNING: ir_drop.tcl falló: $msg"
}