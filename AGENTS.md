# Repository Guidelines

## Scope

This file is for AI agents working in this repository. Treat it as an execution guide for maintaining the development container, not as human contributor documentation.

## Project Structure

Keep changes centered on the small set of top-level artifacts:

- `Dockerfile`: the source of truth for the image
- `.devcontainer/devcontainer.json`: thin editor wrapper around the same image
- `README.md`: user-facing usage instructions
- `scripts/test-image.sh`: build and smoke-test entrypoint
- `scripts/verify-tools.sh`: in-container verification logic
- `task_plan.md`: implementation context and decisions

Do not add new directories or helper scripts unless the task clearly requires them.

## Primary Workflow

This repository exists to produce a Docker image that builds cleanly, runs as `dev`, and provides a working `/workspace` environment. Prefer changes that preserve that contract.

When modifying image behavior, keep these defaults unless the task explicitly changes them:

- base image: Debian 12 / `bookworm-slim`
- default user: `dev`
- default workspace: `/workspace`
- shell: `zsh`

## Editing Rules

If you change installed tools, environment variables, build arguments, runtime behavior, or proxy handling, update `README.md` in the same task.

Keep `Dockerfile` and `scripts/verify-tools.sh` aligned. Do not claim a tool is included unless the image installs it and verification checks it.

Prefer minimal edits over refactoring. This is an infrastructure repo, not a framework.

## Network and Proxy Constraints

Preserve support for `http_proxy`, `https_proxy`, `HTTP_PROXY`, `HTTPS_PROXY`, `no_proxy`, and `NO_PROXY`.

Assume some environments require `--network=host` when proxy endpoints use `127.0.0.1` or `localhost`.

Rust must remain configured for `rsproxy.cn` unless a task explicitly changes that requirement.

## Validation

Before declaring success, run:

```bash
bash scripts/test-image.sh
```

If you make narrower changes and cannot run the full smoke test, run the smallest relevant verification and state the gap explicitly. Never claim build or runtime success without evidence.
