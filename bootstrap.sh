#!/usr/bin/env bash
#
# Configura el clone local del repositorio en la computadora personal.
# Se debe ejecutar una vez después de clonar.
#
#   - Plantilla de mensajes de commit (.gitmessage)
#   - Validación de mensajes de experimentos (.githooks/commit-msg)
#   - Rama de trabajo <usuario-github>/dev
#
# Uso:
#   ./bootstrap.sh <usuario-github>

set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

info()  { printf '[INFO]  %s\n' "$*"; }
warn()  { printf '[WARN]  %s\n' "$*" >&2; }
fatal() { printf '[ERROR] %s\n' "$*" >&2; exit 1; }

[[ $# -eq 1 ]] || fatal "Uso: $0 <usuario-github>"
BRANCH="$1/dev"

cd "${REPO_DIR}"
git rev-parse --is-inside-work-tree >/dev/null 2>&1 || fatal "${REPO_DIR} no es un repositorio git"

# ---------------------------------------------------------------------------
# 1. Configuración del repositorio
# ---------------------------------------------------------------------------

chmod +x .githooks/*

git config commit.template .gitmessage
git config core.hooksPath .githooks
git config push.autoSetupRemote true

info "Plantilla de commit activada"

# ---------------------------------------------------------------------------
# 2. Rama de trabajo
# ---------------------------------------------------------------------------

git fetch --quiet origin

if git show-ref --verify --quiet "refs/heads/${BRANCH}"; then
    git switch --quiet "${BRANCH}"
    info "Rama de trabajo: ${BRANCH} (ya existía)"
elif git show-ref --verify --quiet "refs/remotes/origin/${BRANCH}"; then
    git switch --quiet --track "origin/${BRANCH}"
    info "Rama de trabajo: ${BRANCH} (descargada de origin)"
else
    git switch --quiet --no-track --create "${BRANCH}" origin/main
    info "Rama de trabajo: ${BRANCH} (creada a partir de main)"
fi

# ---------------------------------------------------------------------------
# 3. Identidad
# ---------------------------------------------------------------------------

name=$(git config user.name || true)
email=$(git config user.email || true)

if [[ -z "${name}" || -z "${email}" ]]; then
    warn "Falta configurar la identidad de git:"
    warn "    git config --global user.name  \"Nombre Apellido\""
    warn "    git config --global user.email \"correo@ejemplo.com\""
else
    info "Identidad de git: ${name} <${email}>"
fi
