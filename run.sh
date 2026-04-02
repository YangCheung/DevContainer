#!/usr/bin/env bash

set -euo pipefail

IMAGE_TAG="${IMAGE_TAG:-dev-toolbox:latest}"
WORKSPACE_DIR="${WORKSPACE_DIR:-/workspace}"
CONTAINER_PREFIX="${CONTAINER_PREFIX:-dev-toolbox}"
DEFAULT_PROXY="${DEFAULT_PROXY:-http://127.0.0.1:1080}"

usage() {
  cat <<'EOF'
Usage: bash run.sh [--reset]

Options:
  --reset  Remove the current directory's container before recreating it
EOF
}

container_name_for_path() {
  local path="$1"
  local path_hash

  path_hash="$(printf '%s' "${path}" | sha256sum | cut -c1-12)"
  printf '%s-%s\n' "${CONTAINER_PREFIX}" "${path_hash}"
}

build_proxy_args() {
  local -n network_args_out="$1"
  local -n env_args_out="$2"
  local no_proxy_value="${no_proxy:-${NO_PROXY:-localhost,127.0.0.1,::1}}"

  network_args_out=(--network=host)
  env_args_out=(
    "http_proxy=${DEFAULT_PROXY}"
    "https_proxy=${DEFAULT_PROXY}"
    "HTTP_PROXY=${DEFAULT_PROXY}"
    "HTTPS_PROXY=${DEFAULT_PROXY}"
    "no_proxy=${no_proxy_value}"
    "NO_PROXY=${no_proxy_value}"
  )
}

append_mount_if_exists() {
  local -n mounts_out="$1"
  local source_path="$2"
  local target_path="$3"

  if [[ -e "${source_path}" ]]; then
    mounts_out+=("${source_path}:${target_path}")
  fi
}

append_config_glob_mounts() {
  local mounts_name="$1"
  local -n mounts_out="${mounts_name}"
  local host_home="$2"
  local pattern="$3"
  local match

  shopt -s nullglob
  for match in "${host_home}"/.config/${pattern}; do
    append_mount_if_exists "${mounts_name}" "${match}" "/home/dev/.config/$(basename "${match}")"
  done
  shopt -u nullglob
}

build_home_mount_args() {
  local mounts_name="$1"
  local -n mounts_out="${mounts_name}"
  local host_home="${2:-${HOME}}"

  append_mount_if_exists "${mounts_name}" "${host_home}/.npm" "/home/dev/.npm"
  append_mount_if_exists "${mounts_name}" "${host_home}/.npmrc" "/home/dev/.npmrc"
  append_mount_if_exists "${mounts_name}" "${host_home}/.cargo" "/home/dev/.cargo"
  append_mount_if_exists "${mounts_name}" "${host_home}/.rustup" "/home/dev/.rustup"
  append_mount_if_exists "${mounts_name}" "${host_home}/.claude" "/home/dev/.claude"
  append_mount_if_exists "${mounts_name}" "${host_home}/.codex" "/home/dev/.codex"
  append_mount_if_exists "${mounts_name}" "${host_home}/.gitconfig" "/home/dev/.gitconfig"

  append_config_glob_mounts "${mounts_name}" "${host_home}" "claude*"
  append_config_glob_mounts "${mounts_name}" "${host_home}" "codex*"
  append_config_glob_mounts "${mounts_name}" "${host_home}" "Codex*"
}

mount_specs_to_docker_args() {
  local -n mounts_in="$1"
  local -n docker_args_out="$2"
  local spec

  for spec in "${mounts_in[@]}"; do
    docker_args_out+=(-v "${spec}")
  done
}

build_docker_run_args() {
  local -n docker_run_args_out="$1"
  local container_name="$2"
  local -n proxy_network_args_in="$3"
  local -n proxy_env_args_in="$4"
  local -n mount_specs_in="$5"
  local -a docker_mount_args=()
  local env_arg

  mount_specs_to_docker_args mount_specs_in docker_mount_args

  docker_run_args_out=(
    run
    -d
    --name "${container_name}"
    -w "${WORKSPACE_DIR}"
    "${proxy_network_args_in[@]}"
    "${docker_mount_args[@]}"
  )

  for env_arg in "${proxy_env_args_in[@]}"; do
    docker_run_args_out+=(-e "${env_arg}")
  done

  docker_run_args_out+=("${IMAGE_TAG}" sleep infinity)
}

container_is_running() {
  local container_name="$1"
  local status

  status="$(docker inspect -f '{{.State.Running}}' "${container_name}" 2>/dev/null || true)"
  [[ "${status}" == "true" ]]
}

container_exists() {
  local container_name="$1"
  docker container inspect "${container_name}" >/dev/null 2>&1
}

parse_args() {
  local -n reset_requested_out="$1"
  shift

  reset_requested_out=0

  while (($# > 0)); do
    case "$1" in
      --reset)
        reset_requested_out=1
        ;;
      -h|--help)
        usage
        return 1
        ;;
      *)
        echo "unknown argument: $1" >&2
        usage >&2
        return 1
        ;;
    esac
    shift
  done
}

main() {
  local current_dir container_name reset_requested
  local -a proxy_network_args proxy_env_args mount_specs docker_run_args

  parse_args reset_requested "$@"
  current_dir="$(pwd -P)"
  container_name="$(container_name_for_path "${current_dir}")"

  build_proxy_args proxy_network_args proxy_env_args
  build_home_mount_args mount_specs "${HOME}"
  mount_specs+=("${current_dir}:${WORKSPACE_DIR}")

  if [[ "${reset_requested}" == "1" ]]; then
    docker rm -f "${container_name}" >/dev/null 2>&1 || true
  fi

  if container_is_running "${container_name}"; then
    exec docker exec -it -w "${WORKSPACE_DIR}" "${container_name}" zsh
  fi

  if container_exists "${container_name}"; then
    docker start "${container_name}" >/dev/null
    exec docker exec -it -w "${WORKSPACE_DIR}" "${container_name}" zsh
  fi

  build_docker_run_args docker_run_args "${container_name}" proxy_network_args proxy_env_args mount_specs
  docker "${docker_run_args[@]}" >/dev/null
  exec docker exec -it -w "${WORKSPACE_DIR}" "${container_name}" zsh
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
