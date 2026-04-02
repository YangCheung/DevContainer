#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TARGET_SCRIPT="${SCRIPT_DIR}/run.sh"
INSTALL_BIN_DIR="${INSTALL_BIN_DIR:-${HOME}/.local/bin}"
MANAGE_SHELL_PATH="${MANAGE_SHELL_PATH:-1}"
INSTALL_TARGET="${INSTALL_BIN_DIR}/sandbox"

ensure_path_in_rc() {
  local rc_file="$1"
  local path_dir="$2"
  local export_line="export PATH=\"${path_dir}:\$PATH\""

  touch "${rc_file}"
  if grep -F -- "${export_line}" "${rc_file}" >/dev/null 2>&1; then
    return 0
  fi

  printf '\n%s\n' "${export_line}" >> "${rc_file}"
}

main() {
  mkdir -p "${INSTALL_BIN_DIR}"

  printf '%s\n' \
    '#!/usr/bin/env bash' \
    'set -euo pipefail' \
    "exec \"${TARGET_SCRIPT}\" \"\$@\"" \
    > "${INSTALL_TARGET}"

  chmod +x "${INSTALL_TARGET}"

  if [[ "${MANAGE_SHELL_PATH}" == "1" && "${INSTALL_BIN_DIR}" == "${HOME}/.local/bin" ]]; then
    ensure_path_in_rc "${HOME}/.zshrc" '${HOME}/.local/bin'
    ensure_path_in_rc "${HOME}/.bashrc" '${HOME}/.local/bin'
  fi

  echo "Installed sandbox to ${INSTALL_TARGET}"
  if [[ ":${PATH}:" != *":${INSTALL_BIN_DIR}:"* ]]; then
    echo "Current shell PATH does not include ${INSTALL_BIN_DIR}."
    echo "Open a new shell or run: export PATH=\"${INSTALL_BIN_DIR}:\$PATH\""
  fi
}

main "$@"
