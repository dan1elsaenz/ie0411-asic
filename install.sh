#!/usr/bin/env bash
#
# Prepara el ambiente de trabajo del proyecto IE0411 en el servidor.
#
#   proyecto/
#   ├── scripts/            Scripts del flujo
#   ├── rtl/                Copia del RTL del curso
#   └── WORK/
#       └── scripts -> ../scripts

set -euo pipefail

PROJECT_DIR="${HOME}/ie0411/proyecto"
SHARE_DIR="/share/synopsys/libs/ie0411/CORTEX_M0_CMSDK_SAED05_SRAM_DUAL_CORE"
SAED05_DIR="${SAED05_ROOT:-/share/synopsys/libs/SAED05_EDK}"

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
WORK_DIR="${PROJECT_DIR}/WORK"

info()  { printf '[INFO]  %s\n' "$*"; }
warn()  { printf '[WARN]  %s\n' "$*" >&2; }
fatal() { printf '[ERROR] %s\n' "$*" >&2; exit 1; }

# ---------------------------------------------------------------------------
# 1. ~/ie0411/proyecto
# ---------------------------------------------------------------------------

if [[ ! -d "${PROJECT_DIR}" ]] || [[ "$(cd "${PROJECT_DIR}" && pwd -P)" != "${REPO_DIR}" ]]; then
    fatal "El repositorio debe clonarse en ${PROJECT_DIR}."
fi

for f in common_setup.tcl project_config.tcl dc/dc.tcl dc/rtl.list dc/constraints.sdc icc/icc.tcl; do
    [[ -f "${PROJECT_DIR}/scripts/${f}" ]] || fatal "Falta scripts/${f}"
done

# ---------------------------------------------------------------------------
# 2. WORK/
# ---------------------------------------------------------------------------

mkdir -p "${WORK_DIR}"
info "Directorio de trabajo: ${WORK_DIR}"

if [[ -L "${WORK_DIR}/scripts" ]]; then
    rm "${WORK_DIR}/scripts"
elif [[ -e "${WORK_DIR}/scripts" ]]; then
    fatal "${WORK_DIR}/scripts existe y no es un enlace simbólico"
fi
ln -s ../scripts "${WORK_DIR}/scripts"
info "Enlace: WORK/scripts -> ../scripts"

# ---------------------------------------------------------------------------
# 3. Copia del RTL
# ---------------------------------------------------------------------------

if [[ -d "${PROJECT_DIR}/rtl/rtl" ]]; then
    info "RTL ya copiado en rtl/rtl"
elif [[ -d "${SHARE_DIR}/rtl" ]]; then
    mkdir -p "${PROJECT_DIR}/rtl"
    cp -r "${SHARE_DIR}/rtl" "${PROJECT_DIR}/rtl/"
    info "RTL copiado en rtl/rtl"
else
    warn "No se encontró ${SHARE_DIR}/rtl; no se copió el RTL"
fi

# ---------------------------------------------------------------------------
# 4. Verificaciones del ambiente
# ---------------------------------------------------------------------------

[[ -d "${SHARE_DIR}/rtl" ]] || warn "No existe el RTL del curso: ${SHARE_DIR}/rtl"
[[ -d "${SAED05_DIR}" ]]    || warn "No existe la biblioteca SAED05: ${SAED05_DIR}"

for tool in dc_shell icc2_shell; do
    command -v "${tool}" >/dev/null 2>&1 || warn "${tool} no está en el PATH"
done

# ---------------------------------------------------------------------------
# 5. Cómo correr el flujo
# ---------------------------------------------------------------------------

cat <<EOF

Ejecute las herramientas desde WORK/ para que sus logs.

    cd ${WORK_DIR}
    dc_shell   -f scripts/dc/dc.tcl   | tee dc.log
    icc2_shell -f scripts/icc/icc.tcl | tee icc2.log

EOF
