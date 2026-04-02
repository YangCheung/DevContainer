# Development Container Plan

## Summary

Build a Debian 12 based single-image development container for `docker build/run`, with an optional thin Dev Container wrapper. The image must include common language runtimes, common Linux CLI tools, `Claude Code`, `Codex`, `starship`, and Rust configured against `rsproxy.cn`.

## Key Decisions

- Base image: `debian:bookworm-slim`
- Default user: `dev`
- Primary flow: plain Docker, not Dev Container features
- Architecture: `amd64`
- Proxy-aware build inputs via `http_proxy` / `https_proxy` args
- Rust mirror:
  - `RUSTUP_DIST_SERVER=https://rsproxy.cn`
  - `RUSTUP_UPDATE_ROOT=https://rsproxy.cn/rustup`
  - crates sparse index via `rsproxy-sparse`

## Deliverables

- `Dockerfile`
- `.dockerignore`
- `.devcontainer/devcontainer.json`
- `README.md`
- `scripts/verify-tools.sh`
- `scripts/test-image.sh`

## Verification

- Build the image with Docker
- Run the image and execute `/usr/local/bin/verify-tools`
- Confirm shell, tool versions, Rust mirror config, and basic language workflows

## 2026-04-02 Run Script Plan

### Goal

Add a top-level `run.sh` that reuses one stable container per host project directory, mounts the current directory into `/workspace`, re-enters an existing running container when available, and injects runtime proxy settings for a host-local proxy on `127.0.0.1:1080`.

### Scope

- Create `run.sh`
- Create `install.sh`
- Add a narrow shell test for run-script argument generation
- Update `README.md` to prefer `bash run.sh`

### Decisions

- Container name format: `dev-toolbox-<short-hash>` where the hash is derived from the current absolute path.
- Runtime lifecycle:
  - if container is running: `docker exec -it`
  - if container exists but stopped: `docker start` then `docker exec -it`
  - otherwise: `docker run -it` without `--rm`
- Always mount the current directory to `/workspace`.
- Always use `--network=host` so container processes can reach the host proxy at `127.0.0.1:1080`.
- Default runtime proxy env:
  - `http_proxy=http://127.0.0.1:1080`
  - `https_proxy=http://127.0.0.1:1080`
  - `HTTP_PROXY=http://127.0.0.1:1080`
  - `HTTPS_PROXY=http://127.0.0.1:1080`
- Preserve `no_proxy` / `NO_PROXY` from the host when present, otherwise set a sensible localhost default.
- Prefer host config by bind-mounting existing host directories only:
  - `~/.npm` -> `/home/dev/.npm`
  - `~/.cargo` -> `/home/dev/.cargo`
  - `~/.rustup` -> `/home/dev/.rustup`
  - `~/.codex` -> `/home/dev/.codex`
  - `~/.config/claude*` -> `/home/dev/.config/...`
  - `~/.config/Codex*` / `~/.config/codex*` -> `/home/dev/.config/...`
- Provide a host-side installer that creates a `sandbox` command in `~/.local/bin` and updates common shell rc files when needed.

### Validation

- Run `bash scripts/test-run.sh` for the pure shell behavior.
- Run `bash scripts/test-image.sh` for the full build and smoke test.
