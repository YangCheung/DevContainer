#!/usr/bin/env bash

set -euo pipefail

require_cmd() {
  local cmd="$1"
  command -v "${cmd}" >/dev/null 2>&1 || {
    echo "missing command: ${cmd}" >&2
    exit 1
  }
}

print_version() {
  local cmd="$1"
  shift
  echo "==> ${cmd} $*"
  "$cmd" "$@"
}

required_commands=(
  python3
  node
  npm
  bun
  uv
  rustc
  cargo
  rustup
  go
  git
  gh
  grep
  find
  sed
  rg
  fd
  claude
  codex
  starship
  zsh
)

for cmd in "${required_commands[@]}"; do
  require_cmd "${cmd}"
done

print_version python3 --version
print_version node --version
print_version npm --version
print_version bun --version
print_version uv --version
print_version rustc --version
print_version cargo --version
print_version rustup show active-toolchain
print_version go version
print_version git --version
print_version gh --version
print_version rg --version
print_version fd --version
print_version claude --version
print_version codex --version
print_version starship --version
print_version zsh --version

test -f /home/dev/.cargo/config.toml
grep -F "replace-with = 'rsproxy-sparse'" /home/dev/.cargo/config.toml
grep -F 'registry = "sparse+https://rsproxy.cn/index/"' /home/dev/.cargo/config.toml
grep -F 'git-fetch-with-cli = true' /home/dev/.cargo/config.toml

zsh -ic 'test "$RUSTUP_DIST_SERVER" = "https://rsproxy.cn"'
zsh -ic 'test "$RUSTUP_UPDATE_ROOT" = "https://rsproxy.cn/rustup"'
zsh -ic 'starship explain >/dev/null'

tmpdir="$(mktemp -d)"
trap 'rm -rf "${tmpdir}"' EXIT

pushd "${tmpdir}" >/dev/null
cargo new demo --bin >/dev/null
pushd demo >/dev/null
cargo build >/dev/null
popd >/dev/null
uv venv >/dev/null
npm create vite@latest web -- --template vanilla >/dev/null
go env GOPATH >/dev/null
popd >/dev/null
