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
TABLE="$(dirname "$0")/md_table.sh"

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

    printf '### Síntesis (DC)\n\n'
    {
        printf 'Métrica\tValor\n'
        printf 'WNS de setup (ns)\t%s\n'              "$(value "$dc_wns")"
        printf 'Caminos con violación de setup\t%s\n' "$(value "$dc_setup")"
        printf 'Caminos con violación de hold\t%s\n'  "$(value "$dc_hold")"
        printf 'Área total de celdas (um2)\t%s\n'     "$(value "$dc_area")"
    } | "$TABLE"
    printf '\n'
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

# IR drop máximo por red y presupuesto de potencia usado (ci/full.tcl)
ir_rpt="${ICC2_DIR}/${DESIGN}.ir_drop.rpt"
ir_drop() {
    awk -v n="$1:" '$1 == "Maximum" && $2 == "IR" && $6 == n { print $7 }' "$ir_rpt" 2>/dev/null
}
ir_vdd=$(ir_drop VDD)
ir_vss=$(ir_drop VSS)
ir_budget=$(awk '/Power budget/ { print $(NF-1) }' "$ir_rpt" 2>/dev/null)
ir_pad_zero=$(awk '/^Pad .* Supplies/ && $(NF-2) + 0 == 0 { z = 1 } END { print z + 0 }' "$ir_rpt" 2>/dev/null)

if [[ -n "$ir_vdd" && -n "$ir_vss" ]]; then
    ir_value="${ir_vdd} / ${ir_vss}"
    ir_state=$(awk -v a="$ir_vdd" -v b="$ir_vss" 'BEGIN { print (a < 20 && b < 20) ? "Cumple" : "No cumple" }')
    [[ "$ir_pad_zero" == 1 ]] && ir_state="No válido"
else
    ir_value="n/d"
    ir_state="Sin datos"
fi

# Stage place: sin ruteo detallado; se reportan congestión global y celdas sin PG
congestion="${ICC2_DIR}/${DESIGN}.congestion.rpt"
place_stage=0
[[ -f "$congestion" && ! -f "${ICC2_DIR}/${DESIGN}.routes.rpt" ]] && place_stage=1

overflow=$(awk '/Both Dirs/ && /%/ { line = $0 } END {
        if (match(line, /[0-9.]+%/)) print substr(line, RSTART, RLENGTH - 1) }' \
    "$congestion" 2>/dev/null)

floating=$(awk -F: '/Number of floating std cells/ { gsub(/ /, "", $2); n = n sep $2; sep = " / " } END { print n }' \
    "${ICC2_DIR}/${DESIGN}.pg_connectivity.rpt" 2>/dev/null)

printf '### Implementación física (ICC2)\n\n'
{
    printf 'Especificación\tObtenido\tRequerimiento\tEstado\n'
    printf 'Violaciones de hold\t%s\t0\t%s\n'                "$(value "$hold")"   "$(check "$hold" 0 eq)"
    printf 'Violaciones de setup\t%s\t0\t%s\n'               "$(value "$setup")"  "$(check "$setup" 0 eq)"
    printf 'SRAM macros\t%s\t8\t%s\n'                        "$(value "$sram")"   "$(check "$sram" 8 eq)"
    printf 'IR drop VDD / VSS (mV)\t%s\t< 20\t%s\n'          "$ir_value"          "$ir_state"
    printf 'Utilización (%%)\t%s\t> 35\t%s\n'                "$(value "$util")"   "$(check "$util" 35 gt)"
    printf 'Potencia total (mW)\t%s\t< 15\t%s\n'             "$(value "$power")"  "$(check "$power" 15 lt)"
    printf 'Período de reloj (ns)\t%s\t< 7.5\t%s\n'          "$(value "$period")" "$(check "$period" 7.5 lt)"
    if (( place_stage )); then
        printf 'Violaciones de enrutamiento (DRC)\tNo aplica (sin ruteo)\t< 80\t-\n'
        printf 'Congestión global (%% de GRCs)\t%s\t-\t-\n'  "$(value "$overflow")"
        printf 'Celdas sin PG (VDD / VSS)\t%s\t0 / 0\t-\n'   "$(value "$floating")"
    else
        printf 'Violaciones de enrutamiento (DRC)\t%s\t< 80\t%s\n' "$(value "$drc")"  "$(check "$drc" 80 lt)"
    fi
} | "$TABLE"

cat <<EOF

Peor slack de setup: $(value "$wns") ns.
EOF

if [[ -f "$ir_rpt" ]]; then
    printf '\nIR drop calculado con un presupuesto de %s mW.\n' "$(value "$ir_budget")"
    if [[ "$ir_pad_zero" == 1 ]]; then
        printf '\n> [!WARNING]\n> Un pad virtual entrega 0 mA: el análisis no conectó la corriente a la red y el IR drop no es válido.\n'
    fi
fi
