#!/usr/bin/env bash
#
# Punto de entrada de la llave SSH que usa el runner de lima para ejecutar el
# flujo en merry. Es el único comando que esa llave puede ejecutar:
#
#   command="$HOME/.ci/remote_entry.sh",from="<ip-de-lima>",no-pty,
#   no-port-forwarding,no-X11-forwarding,no-agent-forwarding ssh-ed25519 ...
#
# Se instala en ~/.ci/ y NO se actualiza con el repositorio, para que `sync` no
# pueda reemplazar el script que limita a la llave.
#
# Comandos (llegan en SSH_ORIGINAL_COMMAND):
#
#   sync                 Recibe un git bundle por stdin y deja el clone en ese commit
#   start <etapa>        Lanza en segundo plano check | dc | place | full | images
#   poll <desplazamiento> Imprime el progreso nuevo y una línea "@@STATE <estado> <desplazamiento>"
#   fetch                Entrega por stdout (tar) los reportes de la última corrida
#
# El flujo corre separado de la conexión SSH, por lo que una caída de la red
# no lo interrumpe.

set -uo pipefail

PROJECT_DIR="${HOME}/ie0411/proyecto"
STATE_DIR="${HOME}/.ci/state"
SYNOPSYS_SETUP="/share/synopsys/source_config.sh"
DESIGN_NAME="cmsdk_mcu_system_sram_top"
CI_PROGRESS="^ [A-Z][A-Z0-9 /().:_-]{3,}\$|Information: (Starting|Ending) +'|^  Beginning |^Error|^CI_ERROR:"

PROGRESS="${STATE_DIR}/progress.log"
STATUS="${STATE_DIR}/status"
ARTIFACT="${STATE_DIR}/artifact"

mkdir -p "${STATE_DIR}"

log()  { printf '%s\n' "$*" >> "${PROGRESS}"; }
PIDFILE="${STATE_DIR}/pid"

# Corriendo de verdad: el estado lo dice y el proceso existe (si el servidor se
# reinició, el estado queda en "running" pero no hay proceso)
is_running() {
    [[ "$(cat "${STATUS}" 2>/dev/null)" == running ]] \
        && [[ -s "${PIDFILE}" ]] && kill -0 "$(cat "${PIDFILE}")" 2>/dev/null
}

# ---------------------------------------------------------------------------
# Capturas del layout: abre los bloques de la última corrida place/full con la
# GUI de ICC2 sobre un servidor X virtual
# ---------------------------------------------------------------------------

images_stage() {
    local images_dir="${ARTIFACT}"
    rm -rf "${images_dir}"; mkdir -p "${images_dir}"
    export IMAGES_DIR="${images_dir}" DESIGN_NAME

    cd "${PROJECT_DIR}/WORK" || return 1
    tail -n 1 runs.tsv > "${images_dir}/origen.tsv" 2>/dev/null || true

    local xvfb="${HOME}/xvfb/usr/bin/Xvfb"
    [[ -x "${xvfb}" ]] || xvfb="$(command -v Xvfb || true)"
    [[ -n "${xvfb}" ]] || { log "CI_ERROR: No se encontró Xvfb (esperado en ~/xvfb/usr/bin/Xvfb)."; return 1; }

    local display_file="${STATE_DIR}/xvfb_display"
    : > "${display_file}"
    "${xvfb}" -displayfd 3 -nolisten tcp -screen 0 1920x1080x24 \
        3> "${display_file}" 2> "${STATE_DIR}/xvfb.log" &
    local xvfb_pid=$!

    for _ in $(seq 20); do
        [[ -s "${display_file}" ]] && break
        sleep 0.5
    done
    [[ -s "${display_file}" ]] || { kill "${xvfb_pid}" 2>/dev/null; log "CI_ERROR: Xvfb no arrancó."; return 1; }
    export DISPLAY=":$(tr -d '[:space:]' < "${display_file}")"

    log "CI_STEP: capturas del layout"
    # Grupo de procesos propio y límite de tiempo, por si la GUI se cuelga
    setsid --wait timeout --kill-after=30 1200 \
        icc2_shell -gui -f "${PROJECT_DIR}/ci/gui.tcl" < /dev/null > "${images_dir}/gui.log" 2>&1
    kill "${xvfb_pid}" 2>/dev/null
    rm -f "${images_dir}"/*.idf
    grep '^CI_WARNING:' "${images_dir}/gui.log" | sed 's/^CI_WARNING: */CI_WARNING: /' >> "${PROGRESS}" || true

    if ! compgen -G "${images_dir}/*.png" > /dev/null; then
        tail -n 20 "${images_dir}/gui.log" >> "${PROGRESS}"
        log "CI_ERROR: No se generó ninguna captura; el log completo está en gui.log."
        return 1
    fi
    return 0
}

# ---------------------------------------------------------------------------
# Trabajo en segundo plano (solo lo invoca `start`, nunca el cliente: el
# comando forzado ignora los argumentos que envíe)
# ---------------------------------------------------------------------------

worker() {
    local stage="$1"
    echo $$ > "${PIDFILE}"
    local ci_start="${STATE_DIR}/ci_start"
    local dc_reports="" icc2_reports="" tail_pid=""

    touch "${ci_start}"
    cd "${PROJECT_DIR}" || return 1
    export PROJECT_DIR

    # shellcheck disable=SC1090
    source "${SYNOPSYS_SETUP}"
    for tool in dc_shell icc2_shell; do
        command -v "${tool}" > /dev/null \
            || { log "CI_ERROR: ${tool} no está disponible después de cargar ${SYNOPSYS_SETUP}."; return 1; }
    done
    ./install.sh > /dev/null || { log "CI_ERROR: install.sh falló."; return 1; }
    log "CI_STEP: ambiente listo"

    if [[ "${stage}" == images ]]; then
        images_stage
        return $?
    fi

    rc=0
    if [[ "${stage}" != check ]]; then
        cd "${PROJECT_DIR}/WORK" || return 1

        # Design Compiler
        log "CI_STEP: Design Compiler"
        : > dc.log
        tail -n +1 -F dc.log 2>/dev/null | grep --line-buffered -E "${CI_PROGRESS}" >> "${PROGRESS}" &
        tail_pid=$!
        if ! CI_FLOW_SCRIPT=scripts/dc/dc.tcl \
             dc_shell -f "${PROJECT_DIR}/ci/run.tcl" < /dev/null > dc.log 2>&1; then
            log "CI_ERROR: Design Compiler falló; el log completo está en dc.log."
            rc=1
        else
            for f in "last_DC_results/${DESIGN_NAME}.v" "last_DC_results/${DESIGN_NAME}.sdc"; do
                [[ "${f}" -nt "${ci_start}" ]] || { log "CI_ERROR: Design Compiler no generó ${f}."; rc=1; }
            done
            dc_reports="$(readlink -f last_DC_reports)"
        fi
        sleep 2; kill "${tail_pid}" 2>/dev/null

        # IC Compiler II
        if [[ "${rc}" -eq 0 && ( "${stage}" == place || "${stage}" == full ) ]]; then
            log "CI_STEP: IC Compiler II"
            : > icc2.log
            tail -n +1 -F icc2.log 2>/dev/null | grep --line-buffered -E "${CI_PROGRESS}" >> "${PROGRESS}" &
            tail_pid=$!
            flow_script=../ci/full.tcl
            [[ "${stage}" == place ]] && flow_script=../ci/place.tcl
            if ! CI_FLOW_SCRIPT="${flow_script}" \
                 icc2_shell -f "${PROJECT_DIR}/ci/run.tcl" < /dev/null > icc2.log 2>&1; then
                log "CI_ERROR: IC Compiler II falló; el log completo está en icc2.log."
                rc=1
            else
                results="$(ls -td -- *__ICC2_results 2>/dev/null | head -1)"
                reports="${results%__ICC2_results}__ICC2_reports"
                if [[ "${stage}" == place ]]; then
                    expected=("${reports}/${DESIGN_NAME}.congestion.rpt" "${reports}/${DESIGN_NAME}.pg_connectivity.rpt")
                else
                    expected=("${results}/${DESIGN_NAME}.pnr.gds")
                fi
                for f in "${expected[@]}"; do
                    if [[ -z "${results}" || ! "${f}" -nt "${ci_start}" ]]; then
                        log "CI_ERROR: IC Compiler II no generó ${f##*/} en esta corrida."
                        rc=1
                    fi
                done
                icc2_reports="${PROJECT_DIR}/WORK/${reports}"
            fi
            sleep 2; kill "${tail_pid}" 2>/dev/null
        fi

        # Resumen y reportes
        log "CI_STEP: resumen"
        rm -rf "${ARTIFACT}"; mkdir -p "${ARTIFACT}"
        {
            echo "## Resultados del flujo"
            echo
            printf 'Etapa\tCommit\n`%s`\t`%s`\n' "${stage}" "$(git -C "${PROJECT_DIR}" rev-parse --short HEAD)" \
                | "${PROJECT_DIR}/ci/md_table.sh"
            echo
            if [[ -z "${dc_reports}" ]]; then
                echo "Design Compiler no terminó, por lo que esta corrida no generó reportes."
            else
                "${PROJECT_DIR}/ci/metrics.sh" "${PROJECT_DIR}/scripts/project_config.tcl" \
                    "${dc_reports}" "${icc2_reports}"
            fi
        } > "${ARTIFACT}/resumen.md"
        [[ -f dc.log ]]        && cp dc.log   "${ARTIFACT}/"
        [[ -f icc2.log ]]      && cp icc2.log "${ARTIFACT}/"
        [[ -n "${dc_reports}" ]]   && cp -r "${dc_reports}"   "${ARTIFACT}/DC_reports"
        [[ -n "${icc2_reports}" ]] && cp -r "${icc2_reports}" "${ARTIFACT}/ICC2_reports"
        printf '%s\t%s\t%s\t%s\n' "$(date '+%F %T')" "$(git -C "${PROJECT_DIR}" rev-parse --short HEAD)" \
            "${stage}" "${icc2_reports:-${dc_reports}}" >> "${PROJECT_DIR}/WORK/runs.tsv"
    fi
    return "${rc}"
}

if [[ "${1:-}" == "--worker" ]]; then
    worker "$2"
    echo "done:$?" > "${STATUS}"
    exit 0
fi

# ---------------------------------------------------------------------------
# Comandos que puede pedir el cliente
# ---------------------------------------------------------------------------

read -r cmd arg1 extra <<< "${SSH_ORIGINAL_COMMAND:-}"
[[ -z "${extra:-}" ]] || { echo "Argumentos no permitidos" >&2; exit 126; }

case "${cmd}" in
    sync)
        if is_running; then echo "Hay una corrida en curso; no se puede actualizar el clone." >&2; exit 1; fi
        bundle="$(mktemp "${STATE_DIR}/bundle.XXXXXX")"
        trap 'rm -f "${bundle}"' EXIT
        cat > "${bundle}"
        cd "${PROJECT_DIR}" || { echo "No existe ${PROJECT_DIR}" >&2; exit 1; }
        if [[ -n "$(git status --porcelain --untracked-files=no)" ]]; then
            echo "${PROJECT_DIR} tiene cambios sin commit; no se modificó." >&2; exit 1
        fi
        git fetch --quiet "${bundle}" HEAD && git checkout --quiet --detach FETCH_HEAD || exit 1
        echo "SHA $(git rev-parse --short HEAD)"
        ;;
    start)
        [[ "${arg1:-}" =~ ^(check|dc|place|full|images)$ ]] || { echo "Etapa no válida: ${arg1:-}" >&2; exit 126; }
        if is_running; then echo "Ya hay una corrida en curso." >&2; exit 1; fi
        : > "${PROGRESS}"
        rm -f "${PIDFILE}"
        echo running > "${STATUS}"
        nohup setsid "${HOME}/.ci/remote_entry.sh" --worker "${arg1}" > /dev/null 2>&1 < /dev/null &
        for _ in $(seq 20); do [[ -s "${PIDFILE}" ]] && break; sleep 0.25; done
        [[ -s "${PIDFILE}" ]] || { echo "La corrida no arrancó" >&2; exit 1; }
        echo "started ${arg1}"
        ;;
    poll)
        [[ "${arg1:-}" =~ ^[0-9]+$ ]] || { echo "Desplazamiento no válido" >&2; exit 126; }
        size="$(stat -c %s "${PROGRESS}" 2>/dev/null || echo 0)"
        [[ "${size}" -gt "${arg1}" ]] && tail -c +"$((arg1 + 1))" "${PROGRESS}" | head -c "$((size - arg1))"
        state="$(cat "${STATUS}" 2>/dev/null || echo none)"
        # El proceso murió sin dejar estado final (error del script, reinicio del servidor)
        if [[ "${state}" == running ]] && ! is_running; then state="done:perdido"; fi
        echo "@@STATE ${state} ${size}"
        ;;
    fetch)
        [[ -d "${ARTIFACT}" ]] || { echo "No hay reportes" >&2; exit 1; }
        tar -C "${ARTIFACT}" -cf - .
        ;;
    *)
        echo "Comando no permitido" >&2
        exit 126
        ;;
esac
