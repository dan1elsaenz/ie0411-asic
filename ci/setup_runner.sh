#!/usr/bin/env bash
#
# Instala y registra el runner de GitHub Actions en la cuenta actual de merry,
# y lo mantiene activo mediante cron. Se ejecuta una sola vez por persona.
#
# Uso:
#   ci/setup_runner.sh <usuario-github> [token]
#
# Si no se indica el token, se solicita de forma interactiva.

set -euo pipefail

REPO="dan1elsaenz/ie0411-proyecto"
RUNNER_DIR="${HOME}/actions-runner"
KEEPALIVE="${HOME}/ie0411/proyecto/ci/runner_keepalive.sh"

info()  { printf '[INFO]  %s\n' "$*"; }
fatal() { printf '[ERROR] %s\n' "$*" >&2; exit 1; }

# ---------------------------------------------------------------------------
# 1. Argumentos y verificaciones
# ---------------------------------------------------------------------------

[[ $# -ge 1 && $# -le 2 ]] || fatal "Uso: $0 <usuario-github> [token]"
GH_USER="$1"
TOKEN="${2:-}"

if [[ -z "${TOKEN}" ]]; then
    read -rsp "Token de registro: " TOKEN
    echo
fi
[[ -n "${TOKEN}" ]] || fatal "El token de registro es obligatorio"

[[ -x "${KEEPALIVE}" ]] || fatal "No se encontró ${KEEPALIVE}; clone el repositorio y ejecute install.sh"

if [[ -f "${RUNNER_DIR}/.runner" ]]; then
    fatal "Ya existe un runner registrado en ${RUNNER_DIR}"
fi

# ---------------------------------------------------------------------------
# 2. Descarga de la versión más reciente
# ---------------------------------------------------------------------------

version=$(curl -fsSL https://api.github.com/repos/actions/runner/releases/latest \
    | sed -n 's/.*"tag_name": *"v\([^"]*\)".*/\1/p')
[[ -n "${version}" ]] || fatal "No se pudo obtener la versión más reciente del runner"

mkdir -p "${RUNNER_DIR}"
cd "${RUNNER_DIR}"
curl -fsSL "https://github.com/actions/runner/releases/download/v${version}/actions-runner-linux-x64-${version}.tar.gz" \
    | tar xz
info "Runner ${version} descargado en ${RUNNER_DIR}"

# ---------------------------------------------------------------------------
# 3. Registro
# ---------------------------------------------------------------------------

# Sin libicu el runner requiere el modo de globalización invariante de .NET
if ! ldconfig -p 2>/dev/null | grep -q libicu; then
    export DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1
    echo "DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1" >> .env
fi

if ! ./config.sh --url "https://github.com/${REPO}" \
                 --token "${TOKEN}" \
                 --name "merry-${GH_USER}" \
                 --labels "${GH_USER}" \
                 --unattended --replace > config.log 2>&1; then
    tail -n 20 config.log >&2
    fatal "No se pudo registrar el runner; el detalle está en ${RUNNER_DIR}/config.log"
fi
info "Runner registrado como merry-${GH_USER} con la etiqueta ${GH_USER}"

# ---------------------------------------------------------------------------
# 4. Cron e inicio
# ---------------------------------------------------------------------------

current_cron=$(crontab -l 2>/dev/null || true)
{
    printf '%s\n' "${current_cron}" | grep -v -e runner_keepalive -e '^$' || true
    echo "@reboot ${KEEPALIVE}"
    echo "*/10 * * * * ${KEEPALIVE}"
} | crontab -
info "Tareas de cron configuradas"

"${KEEPALIVE}"
info "Runner iniciado; verifique su estado con una corrida 'check'"
