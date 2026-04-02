#!/usr/bin/env bash

set -euo pipefail

IMAGE_TAG="${IMAGE_TAG:-devcontainer-smoke:local}"
WORKDIR="${WORKDIR:-/workspace}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

build_args=()
network_args=()

if [[ -n "${BASE_IMAGE:-}" ]]; then
  build_args+=(--build-arg "BASE_IMAGE=${BASE_IMAGE}")
fi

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
docker build "${network_args[@]}" "${build_args[@]}" -t "${IMAGE_TAG}" "${PROJECT_ROOT}"

echo "Running verification inside ${IMAGE_TAG}"
docker run --rm \
  "${network_args[@]}" \
  -e "http_proxy=${http_proxy:-}" \
  -e "https_proxy=${https_proxy:-}" \
  -e "HTTP_PROXY=${HTTP_PROXY:-}" \
  -e "HTTPS_PROXY=${HTTPS_PROXY:-}" \
  -e "no_proxy=${no_proxy:-}" \
  -e "NO_PROXY=${NO_PROXY:-}" \
  -w "${WORKDIR}" \
  "${IMAGE_TAG}" \
  /usr/local/bin/verify-tools
