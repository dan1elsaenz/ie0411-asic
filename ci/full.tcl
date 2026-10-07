###############################################################################
# STAGE FULL PARA CI
#
# Ejecuta scripts/icc/icc.tcl completo y luego scripts/icc/ir_drop.tcl.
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
