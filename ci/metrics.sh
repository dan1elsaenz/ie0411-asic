#!/usr/bin/env bash
#
# Genera un resumen en Markdown con las métricas de la Tabla 1 del enunciado
# a partir de los reportes de DC y, si se indica, de ICC2.
#
# Uso:
#   ci/metrics.sh <project_config.tcl> <dc_reports_dir> [icc2_reports_dir]

set -uo pipefail

CONFIG="$1"
DC_DIR="$2"
ICC2_DIR="${3:-}"
DESIGN="cmsdk_mcu_system_sram_top"

# Valor o "n/d" si no se pudo extraer
value() {
    if [[ -n "$1" ]]; then echo "$1"; else echo "n/d"; fi
}

# Estado de una especificación: check <valor> <límite> <lt|gt|eq>
check() {
    awk -v v="$1" -v lim="$2" -v op="$3" 'BEGIN {
        if (v == "") { print "Sin datos"; exit }
        pass = (op == "lt" && v < lim) || (op == "gt" && v > lim) || (op == "eq" && v == lim)
        print (pass ? "Cumple" : "No cumple")
    }'
}

period=$(awk '$1 == "set" && $2 == "CLOCK_PERIOD_NS" { print $3 }' "$CONFIG" 2>/dev/null)

# ---------------------------------------------------------------------------
# Síntesis (DC)
# ---------------------------------------------------------------------------

dc_qor="${DC_DIR}/${DESIGN}.qor.rpt"

if [[ -f "$dc_qor" ]]; then
    dc_wns=$(awk   '/Design  WNS:/          { print $3 }'  "$dc_qor")
    dc_setup=$(awk '/Design  WNS:/          { print $NF }' "$dc_qor")
    dc_hold=$(awk  '/Design \(Hold\)  WNS:/ { print $NF }' "$dc_qor")
    dc_area=$(awk  '/Total cell area:/      { print $4 }'  "${DC_DIR}/${DESIGN}.area.rpt" 2>/dev/null)

    cat <<EOF
### Síntesis (DC)

| Métrica                        | Valor |
|--------------------------------|-------|
| WNS de setup (ns)              | $(value "$dc_wns") |
| Caminos con violación de setup | $(value "$dc_setup") |
| Caminos con violación de hold  | $(value "$dc_hold") |
| Área total de celdas (um2)     | $(value "$dc_area") |

EOF
fi

# ---------------------------------------------------------------------------
# Implementación física (ICC2)
# ---------------------------------------------------------------------------

[[ -n "$ICC2_DIR" && -d "$ICC2_DIR" ]] || exit 0

qor="${ICC2_DIR}/${DESIGN}.qor.rpt"

# Violaciones: suma sobre todos los escenarios y grupos de caminos
setup=$(awk -F: '/No. of Violating Paths:/ { s += $2 } END { if (NR) print s + 0 }' "$qor" 2>/dev/null)
hold=$(awk  -F: '/No. of Hold Violations:/ { s += $2 } END { if (NR) print s + 0 }' "$qor" 2>/dev/null)
wns=$(awk   -F: '/Critical Path Slack:/ { v = $2 + 0; if (min == "" || v < min) min = v } END { print min }' \
    "$qor" 2>/dev/null)

sram=$(awk -F= '/SRAM macro count/ { gsub(/ /, "", $2); print $2 }' \
    "${ICC2_DIR}/${DESIGN}.sram_status.rpt" 2>/dev/null)

util=$(awk -F: '/^Utilization Ratio:/ { gsub(/[ \t]/, "", $2); printf "%.2f", $2 * 100 }' \
    "${ICC2_DIR}/${DESIGN}.placement_utilization.rpt" 2>/dev/null)

# Potencia total del bloque superior, convertida a mW según la unidad del reporte
power=$(awk -v d="$DESIGN" '
    /Dynamic Power Unit/ {
        u = $NF
        f = (u ~ /^1nW/) ? 1e-6 : (u ~ /^1uW/) ? 1e-3 : (u ~ /^1mW/) ? 1 : (u ~ /^1W/) ? 1e3 : 0
    }
    $1 == d && NF >= 5 && f { printf "%.4f", $5 * f; exit }' \
    "${ICC2_DIR}/${DESIGN}.power.rpt" 2>/dev/null)

drc=$(awk -F= '/Total number of DRCs/ { gsub(/ /, "", $2); n = $2 } END { print n }' \
    "${ICC2_DIR}/${DESIGN}.routes.rpt" 2>/dev/null)

cat <<EOF
### Implementación física (ICC2)

| Especificación                    | Obtenido | Requerimiento | Estado |
|-----------------------------------|----------|---------------|--------|
| Violaciones de hold               | $(value "$hold") | 0 | $(check "$hold" 0 eq) |
| Violaciones de setup              | $(value "$setup") | 0 | $(check "$setup" 0 eq) |
| SRAM macros                       | $(value "$sram") | 8 | $(check "$sram" 8 eq) |
| IR drop VDD / VSS                 | Ver \`ir_drop.tcl\` | < 20 mV | Manual |
| Utilización (%)                   | $(value "$util") | > 40 | $(check "$util" 40 gt) |
| Potencia total (mW)               | $(value "$power") | < 4 | $(check "$power" 4 lt) |
| Período de reloj (ns)             | $(value "$period") | < 5 | $(check "$period" 5 lt) |
| Violaciones de enrutamiento (DRC) | $(value "$drc") | < 80 | $(check "$drc" 80 lt) |

Peor slack de setup: $(value "$wns") ns.
EOF
