#!/usr/bin/env bash
#
# Inicia el runner de GitHub Actions si no está corriendo
#
#   @reboot      $HOME/ie0411/proyecto/ci/runner_keepalive.sh
#   */10 * * * * $HOME/ie0411/proyecto/ci/runner_keepalive.sh

RUNNER_DIR="${RUNNER_DIR:-$HOME/actions-runner}"

if pgrep -u "$(id -u)" -f "${RUNNER_DIR}/bin/Runner.Listener" >/dev/null; then
    exit 0
fi

cd "${RUNNER_DIR}" || exit 1
nohup ./run.sh >> runner.log 2>&1 &
