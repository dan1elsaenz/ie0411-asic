#!/usr/bin/env bash
#
# Instala, desde lima, el flujo `flow-lima`: un runner de GitHub Actions en lima
# (que llega a GitHub) que ejecuta DC e ICC2 en merry a través de una llave SSH
# restringida. Se ejecuta una sola vez por persona, en lima.
#
# Uso:
#   ci/setup_lima_runner.sh <usuario-github> <usuario-merry> [token] [--cron]
#
#   usuario-github   Etiqueta del runner: lima-<usuario-github>
#   usuario-merry    Cuenta propia en merry (donde está ~/ie0411/proyecto)
#   token            Token de registro (admin.md). Si se omite y hace falta, se pide.
#   --cron           Reinicia el runner con cron (@reboot y cada 10 minutos)
#
# Qué hace (cada paso se omite si ya está hecho):
#   1. Crea la llave ~/.ssh/ci_merry y el alias merry-ci en ~/.ssh/config
#   2. Instala ci/remote_entry.sh en ~/.ci/ de merry y autoriza la llave, limitada
#      a ese único comando y a la IP de lima. Pide la contraseña de merry una vez
#   3. Instala y registra el runner en ~/actions-runner-ie0411-lima
#   4. Comprueba la conexión con merry

set -euo pipefail

REPO="dan1elsaenz/ie0411-proyecto"
RUNNER_DIR="${HOME}/actions-runner-ie0411-lima"
KEY="${HOME}/.ssh/ci_merry"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
ENTRY="${HERE}/remote_entry.sh"

info()  { printf '[INFO]  %s\n' "$*"; }
warn()  { printf '[WARN]  %s\n' "$*" >&2; }
fatal() { printf '[ERROR] %s\n' "$*" >&2; exit 1; }

# ---------------------------------------------------------------------------
# 1. Argumentos y verificaciones
# ---------------------------------------------------------------------------

CRON=0
args=()
for a in "$@"; do
    if [[ "$a" == --cron ]]; then CRON=1; else args+=("$a"); fi
done
[[ ${#args[@]} -ge 2 && ${#args[@]} -le 3 ]] \
    || fatal "Uso: $0 <usuario-github> <usuario-merry> [token] [--cron]"
GH_USER="${args[0]}"
MERRY_USER="${args[1]}"
TOKEN="${args[2]:-}"

[[ -f "${ENTRY}" ]] || fatal "No se encontró ${ENTRY}"
for tool in ssh ssh-keygen curl tar getent ip; do
    command -v "${tool}" > /dev/null || fatal "Falta ${tool}"
done

getent hosts merry > /dev/null || fatal "lima no resuelve el nombre merry"
MERRY_IP="$(getent hosts merry | awk '{print $1; exit}')"
# IP de lima vista desde merry (la que se fija con from= en authorized_keys)
LIMA_IP="$(ip route get "${MERRY_IP}" | sed -n 's/.* src \([0-9.]*\).*/\1/p' | head -n 1)"
[[ -n "${LIMA_IP}" ]] || fatal "No se pudo determinar la IP de lima hacia merry"
info "lima (${LIMA_IP}) -> merry (${MERRY_IP}) como ${MERRY_USER}"

# ---------------------------------------------------------------------------
# 2. Llave y alias merry-ci
# ---------------------------------------------------------------------------

mkdir -p "${HOME}/.ssh"
chmod 700 "${HOME}/.ssh"

if [[ ! -f "${KEY}" ]]; then
    ssh-keygen -q -t ed25519 -N "" -C "ci-lima-to-merry-${GH_USER}" -f "${KEY}"
    info "Llave creada: ${KEY}"
fi
chmod 600 "${KEY}"

if ! grep -q '^Host merry-ci$' "${HOME}/.ssh/config" 2> /dev/null; then
    cat >> "${HOME}/.ssh/config" << EOF

Host merry-ci
    HostName merry
    User ${MERRY_USER}
    IdentityFile ${KEY}
    IdentitiesOnly yes
    BatchMode yes
    StrictHostKeyChecking accept-new
    ServerAliveInterval 15
EOF
    chmod 600 "${HOME}/.ssh/config"
    info "Alias merry-ci agregado a ~/.ssh/config"
fi

# ---------------------------------------------------------------------------
# 3. Autorización en merry
# ---------------------------------------------------------------------------

if ssh -o ConnectTimeout=15 merry-ci "poll 0" 2> /dev/null | grep -q '^@@STATE'; then
    info "merry ya acepta la llave; se omite la autorización"
else
    PUB="$(cat "${KEY}.pub")"
    LINE="from=\"${LIMA_IP}\",command=\"\$HOME/.ci/remote_entry.sh\",no-pty,no-port-forwarding,no-X11-forwarding,no-agent-forwarding ${PUB}"

    info "Se pedirá la contraseña de ${MERRY_USER}@merry (una sola vez)"
    # shellcheck disable=SC2029
    ssh -o IdentitiesOnly=no "${MERRY_USER}@merry" "
        set -e
        [[ -d ~/ie0411/proyecto/.git ]] || echo '[WARN]  merry no tiene ~/ie0411/proyecto; hay que clonarlo antes de lanzar el flujo.' >&2
        mkdir -p ~/.ci ~/.ssh && chmod 700 ~/.ssh
        cat > ~/.ci/remote_entry.sh && chmod 700 ~/.ci/remote_entry.sh
        touch ~/.ssh/authorized_keys && chmod 600 ~/.ssh/authorized_keys
        grep -qF '${PUB}' ~/.ssh/authorized_keys || printf '%s\n' '${LINE}' >> ~/.ssh/authorized_keys
    " < "${ENTRY}"
    info "remote_entry.sh instalado y llave autorizada en merry"
fi

# ---------------------------------------------------------------------------
# 4. Runner
# ---------------------------------------------------------------------------

if [[ -f "${RUNNER_DIR}/.runner" ]]; then
    info "Ya existe un runner registrado en ${RUNNER_DIR}"
else
    if [[ -z "${TOKEN}" ]]; then
        read -rsp "Token de registro: " TOKEN
        echo
    fi
    [[ -n "${TOKEN}" ]] || fatal "El token de registro es obligatorio"

    version="$(curl -fsSL https://api.github.com/repos/actions/runner/releases/latest \
        | sed -n 's/.*"tag_name": *"v\([^"]*\)".*/\1/p')"
    [[ -n "${version}" ]] || fatal "No se pudo obtener la versión más reciente del runner"

    mkdir -p "${RUNNER_DIR}"
    cd "${RUNNER_DIR}"
    curl -fsSL "https://github.com/actions/runner/releases/download/v${version}/actions-runner-linux-x64-${version}.tar.gz" \
        | tar xz
    info "Runner ${version} descargado en ${RUNNER_DIR}"

    # Sin libicu el runner requiere el modo de globalización invariante de .NET
    if ! ldconfig -p 2> /dev/null | grep -q libicu; then
        export DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1
    fi

    ./config.sh --unattended \
        --url "https://github.com/${REPO}" \
        --token "${TOKEN}" \
        --name "lima-${GH_USER}" \
        --labels "lima-${GH_USER}" \
        --replace > /dev/null
    info "Runner registrado como lima-${GH_USER}"
fi

# ---------------------------------------------------------------------------
# 5. Arranque
# ---------------------------------------------------------------------------

if pgrep -u "$(id -u)" -f "${RUNNER_DIR}/bin/Runner.Listener" > /dev/null; then
    info "El runner ya está corriendo"
else
    cd "${RUNNER_DIR}"
    if ! ldconfig -p 2> /dev/null | grep -q libicu; then
        export DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1
    fi
    # Sin RUNNER_TRACKING_ID el runner no se cierra con la sesión SSH
    env -u RUNNER_TRACKING_ID setsid nohup ./run.sh >> runner.log 2>&1 < /dev/null &
    sleep 5
    info "Runner iniciado (log: ${RUNNER_DIR}/runner.log)"
fi

if [[ "${CRON}" -eq 1 ]]; then
    KEEPALIVE="${HOME}/.ci/runner_keepalive.sh"
    mkdir -p "${HOME}/.ci"
    cat > "${KEEPALIVE}" << EOF
#!/usr/bin/env bash
# Inicia el runner de lima si no está corriendo
RUNNER_DIR="${RUNNER_DIR}"
pgrep -u "\$(id -u)" -f "\${RUNNER_DIR}/bin/Runner.Listener" > /dev/null && exit 0
cd "\${RUNNER_DIR}" || exit 1
ldconfig -p 2> /dev/null | grep -q libicu || export DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1
env -u RUNNER_TRACKING_ID setsid nohup ./run.sh >> runner.log 2>&1 < /dev/null &
EOF
    chmod 700 "${KEEPALIVE}"
    ( crontab -l 2> /dev/null | grep -vF "${KEEPALIVE}" || true
      echo "@reboot ${KEEPALIVE}"
      echo "*/10 * * * * ${KEEPALIVE}" ) | crontab -
    info "Cron instalado (@reboot y cada 10 minutos)"
else
    info "Sin cron: si lima se reinicia, el runner no vuelve solo (use --cron)"
fi

# ---------------------------------------------------------------------------
# 6. Verificación
# ---------------------------------------------------------------------------

if ssh -o ConnectTimeout=15 merry-ci "poll 0" 2> /dev/null | grep -q '^@@STATE'; then
    info "Conexión con merry correcta"
else
    fatal "merry-ci no responde; revise la llave en ~/.ssh/authorized_keys de merry"
fi

echo
info "Listo. En GitHub: Actions > flow-lima > Run workflow (etiqueta del runner: lima-${GH_USER})."
