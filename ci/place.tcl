###############################################################################
# STAGE PLACE PARA CI
#
# Ejecuta scripts/icc/icc.tcl hasta placement y
# genera reportes para evaluar el floorplan.
#
# Uso (desde WORK/):
#   CI_FLOW_SCRIPT=../ci/place.tcl icc2_shell -f ../ci/run.tcl
###############################################################################

set ci_marker {source "${ICC_SCRIPT_DIR}/cts.tcl"}

set fh [open scripts/icc/icc.tcl]
set ci_flow [read $fh]
close $fh

set ci_cut [string first $ci_marker $ci_flow]
if {$ci_cut < 0} {
    error "No se encontró el punto de corte en icc.tcl: $ci_marker"
}

eval [string range $ci_flow 0 [expr {$ci_cut - 1}]]


# Reportes

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.congestion.rpt {
    route_global -congestion_map_only true
    report_congestion
}

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.pg_connectivity.rpt {
    check_pg_connectivity \
        -nets [list $NDM_POWER_NET $NDM_GROUND_NET]
}

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.placement_utilization.rpt {
    report_utilization -verbose
}

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.legality.rpt {
    check_legality -verbose
}

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.sram_status.rpt {
    set SRAM_MACROS [get_cells -hierarchical -filter "ref_name == $SRAM_MACRO_REF"]
    puts "SRAM macro count = [sizeof_collection $SRAM_MACROS]"
}

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.qor.rpt {
    report_qor
}

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.slow.max.tim {
    report_timing -scenarios func_slow -delay max -max_paths 10 -nosplit
}

redirect -file ${REPORTS_DIR}/${DESIGN_NAME}.power.rpt {
    report_power -nosplit -hier
}