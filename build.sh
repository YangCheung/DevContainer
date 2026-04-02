#!/usr/bin/env bash

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="${SCRIPT_DIR}"

IMAGE_TAG="${IMAGE_TAG:-dev-toolbox:latest}"
BASE_IMAGE="${BASE_IMAGE:-debian:bookworm-slim}"
NODE_VERSION="${NODE_VERSION:-22.22.2}"
BUN_VERSION="${BUN_VERSION:-1.3.11}"
UV_VERSION="${UV_VERSION:-0.11.3}"
RUST_TOOLCHAIN_VERSION="${RUST_TOOLCHAIN_VERSION:-1.94.1}"
GO_VERSION="${GO_VERSION:-1.26.1}"
STARSHIP_VERSION="${STARSHIP_VERSION:-1.24.2}"
CLAUDE_CODE_VERSION="${CLAUDE_CODE_VERSION:-2.1.90}"
CODEX_VERSION="${CODEX_VERSION:-0.118.0}"

build_args=(
  --build-arg "BASE_IMAGE=${BASE_IMAGE}"
  --build-arg "NODE_VERSION=${NODE_VERSION}"
  --build-arg "BUN_VERSION=${BUN_VERSION}"
  --build-arg "UV_VERSION=${UV_VERSION}"
  --build-arg "RUST_TOOLCHAIN_VERSION=${RUST_TOOLCHAIN_VERSION}"
  --build-arg "GO_VERSION=${GO_VERSION}"
  --build-arg "STARSHIP_VERSION=${STARSHIP_VERSION}"
  --build-arg "CLAUDE_CODE_VERSION=${CLAUDE_CODE_VERSION}"
  --build-arg "CODEX_VERSION=${CODEX_VERSION}"
)
network_args=()

for name in http_proxy https_proxy HTTP_PROXY HTTPS_PROXY no_proxy NO_PROXY; do
  value="${!name:-}"
  if [[ -n "${value}" ]]; then
    build_args+=(--build-arg "${name}=${value}")
    if [[ "${value}" == *"127.0.0.1"* || "${value}" == *"localhost"* ]]; then
      network_args=(--network=host)
    fi
  fi
done

echo "Building ${IMAGE_TAG} from ${PROJECT_ROOT}"
echo "Base image: ${BASE_IMAGE}"
echo "Node: ${NODE_VERSION}, Bun: ${BUN_VERSION}, uv: ${UV_VERSION}, Rust: ${RUST_TOOLCHAIN_VERSION}, Go: ${GO_VERSION}"

docker build \
  "${network_args[@]}" \
  "${build_args[@]}" \
  -t "${IMAGE_TAG}" \
  "${PROJECT_ROOT}"
