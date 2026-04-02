#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

source "${PROJECT_ROOT}/run.sh"

assert_eq() {
  local expected="$1"
  local actual="$2"
  local message="$3"

  if [[ "${expected}" != "${actual}" ]]; then
    echo "assertion failed: ${message}" >&2
    echo "expected: ${expected}" >&2
    echo "actual:   ${actual}" >&2
    exit 1
  fi
}

assert_contains() {
  local needle="$1"
  shift
  local item

  for item in "$@"; do
    if [[ "${item}" == "${needle}" ]]; then
      return 0
    fi
  done

  echo "assertion failed: missing item ${needle}" >&2
  printf 'items:\n' >&2
  printf '  %s\n' "$@" >&2
  exit 1
}

assert_ends_with_sequence() {
  local -n haystack_ref="$1"
  shift
  local -a expected=("$@")
  local haystack_len="${#haystack_ref[@]}"
  local expected_len="${#expected[@]}"
  local i

  if (( haystack_len < expected_len )); then
    echo "assertion failed: sequence longer than haystack" >&2
    exit 1
  fi

  for (( i = 0; i < expected_len; i++ )); do
    if [[ "${haystack_ref[haystack_len - expected_len + i]}" != "${expected[i]}" ]]; then
      echo "assertion failed: sequence mismatch at offset ${i}" >&2
      printf 'expected tail:\n  %s\n' "${expected[@]}" >&2
      printf 'actual tail:\n  %s\n' "${haystack_ref[@]:haystack_len - expected_len}" >&2
      exit 1
    fi
  done
}

assert_command_fails() {
  if "$@" >/dev/null 2>&1; then
    echo "assertion failed: command unexpectedly succeeded: $*" >&2
    exit 1
  fi
}

assert_file_contains() {
  local file_path="$1"
  local expected_text="$2"

  if ! grep -F -- "${expected_text}" "${file_path}" >/dev/null 2>&1; then
    echo "assertion failed: expected text not found in ${file_path}" >&2
    echo "expected text: ${expected_text}" >&2
    exit 1
  fi
}

main() {
  local path="/tmp/example/project"
  local expected_hash
  expected_hash="$(printf '%s' "${path}" | sha256sum | cut -c1-12)"

  assert_eq \
    "dev-toolbox-${expected_hash}" \
    "$(container_name_for_path "${path}")" \
    "container name should be stable and derived from the absolute path"

  local proxy_args=()
  local env_args=()
  local mounts=()
  local run_args=()
  local reset_requested=0
  local temp_home
  local temp_bin
  local installed_wrapper
  temp_home="$(mktemp -d)"
  temp_bin="$(mktemp -d)"
  trap 'rm -rf "${temp_home:-}" "${temp_bin:-}"' EXIT

  mkdir -p \
    "${temp_home}/.npm" \
    "${temp_home}/.cargo" \
    "${temp_home}/.rustup" \
    "${temp_home}/.codex" \
    "${temp_home}/.config/claude" \
    "${temp_home}/.config/codex"

  build_proxy_args proxy_args env_args
  build_home_mount_args mounts "${temp_home}"
  build_docker_run_args run_args "dev-toolbox-test" proxy_args env_args mounts
  parse_args reset_requested --reset

  assert_contains "--network=host" "${proxy_args[@]}"
  assert_contains "http_proxy=http://127.0.0.1:1080" "${env_args[@]}"
  assert_contains "HTTPS_PROXY=http://127.0.0.1:1080" "${env_args[@]}"
  assert_contains "${temp_home}/.npm:/home/dev/.npm" "${mounts[@]}"
  assert_contains "${temp_home}/.cargo:/home/dev/.cargo" "${mounts[@]}"
  assert_contains "${temp_home}/.rustup:/home/dev/.rustup" "${mounts[@]}"
  assert_contains "${temp_home}/.codex:/home/dev/.codex" "${mounts[@]}"
  assert_contains "${temp_home}/.config/claude:/home/dev/.config/claude" "${mounts[@]}"
  assert_contains "${temp_home}/.config/codex:/home/dev/.config/codex" "${mounts[@]}"
  assert_contains "--name" "${run_args[@]}"
  assert_contains "dev-toolbox-test" "${run_args[@]}"
  assert_ends_with_sequence run_args "${IMAGE_TAG}" "sleep" "infinity"
  assert_eq "1" "${reset_requested}" "--reset should enable container reset"
  assert_command_fails parse_args reset_requested --unexpected

  INSTALL_BIN_DIR="${temp_bin}" MANAGE_SHELL_PATH=0 bash "${PROJECT_ROOT}/install.sh"
  installed_wrapper="${temp_bin}/sandbox"
  test -x "${installed_wrapper}"
  bash -n "${installed_wrapper}"
  assert_file_contains "${installed_wrapper}" "${PROJECT_ROOT}/run.sh"
}

main "$@"
