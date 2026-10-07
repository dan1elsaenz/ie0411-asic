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

if [[ -d "${PROJECT_DIR}/rtl" ]]; then
    info "RTL ya copiado en rtl/"
elif [[ -d "${SHARE_DIR}/rtl" ]]; then
    cp -r "${SHARE_DIR}/rtl" "${PROJECT_DIR}/rtl"
    info "RTL copiado en rtl/"
else
    warn "No se encontró ${SHARE_DIR}/rtl; no se copió el RTL"
fi

# ---------------------------------------------------------------------------
# 4. Xvfb (capturas del layout)
# ---------------------------------------------------------------------------

XVFB_DIR="${HOME}/xvfb"

if [[ -x "${XVFB_DIR}/usr/bin/Xvfb" ]] || command -v Xvfb >/dev/null 2>&1; then
    info "Xvfb disponible"
else
    info "Instalando Xvfb en ${XVFB_DIR}"
    if mkdir -p "${XVFB_DIR}" \
       && dnf download --quiet --destdir "${XVFB_DIR}" xorg-x11-server-Xvfb \
       && (cd "${XVFB_DIR}" && rpm2cpio xorg-x11-server-Xvfb-*.rpm | cpio -idm --quiet) \
       && [[ -x "${XVFB_DIR}/usr/bin/Xvfb" ]]; then
        info "Xvfb instalado"
    else
        warn "No se pudo instalar Xvfb; la etapa images no funcionará"
    fi
fi

# ---------------------------------------------------------------------------
# 5. Comando de la llave de lima (solo si flow-lima ya está instalado)
# ---------------------------------------------------------------------------

ENTRY="${HOME}/.ci/remote_entry.sh"

if [[ -f "${ENTRY}" ]] && ! cmp -s "${REPO_DIR}/ci/remote_entry.sh" "${ENTRY}"; then
    # Copia y mv: el worker en curso sigue leyendo el archivo anterior
    cp "${REPO_DIR}/ci/remote_entry.sh" "${ENTRY}.new"
    chmod 700 "${ENTRY}.new"
    mv -f "${ENTRY}.new" "${ENTRY}"
    info "remote_entry.sh actualizado en ~/.ci/"
fi

# ---------------------------------------------------------------------------
# 6. Verificaciones del ambiente
# ---------------------------------------------------------------------------

[[ -d "${SHARE_DIR}/rtl" ]] || warn "No existe el RTL del curso: ${SHARE_DIR}/rtl"
[[ -d "${SAED05_DIR}" ]]    || warn "No existe la biblioteca SAED05: ${SAED05_DIR}"

for tool in dc_shell icc2_shell; do
    command -v "${tool}" >/dev/null 2>&1 || warn "${tool} no está en el PATH"
done

# ---------------------------------------------------------------------------
# 7. Cómo correr el flujo
# ---------------------------------------------------------------------------

cat <<EOF

Ejecute las herramientas desde WORK/

    cd ${WORK_DIR}
    dc_shell   -f scripts/dc/dc.tcl   | tee dc.log
    icc2_shell -f scripts/icc/icc.tcl | tee icc2.log

EOF
