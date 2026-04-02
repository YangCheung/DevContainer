# Dev Toolbox Container

单镜像开发调试容器，内置常用语言运行时、Linux CLI 工具、`Claude Code`、`Codex`，默认使用 `zsh` + `starship`。

## Overview

这个 image 适合本地开发、调试、临时进入统一工具环境，或者直接作为 VS Code / Cursor devcontainer 基础镜像。

内置内容：

- 语言环境：Python 3、Node.js、Bun、uv、Rust、Go
- 常用工具：`git`、`gh`、`grep`、`find`、`sed`、`rg`、`fd`、`jq`、`fzf`、`vim`、`nano`
- AI CLI：`Claude Code`、`Codex`
- Shell：`zsh`、`starship`
- Rust 默认配置为使用 `rsproxy.cn`

容器默认用户为 `dev`，默认工作目录为 `/workspace`。

## Quick Start

### 1. 构建镜像

推荐直接使用仓库根目录的 `build.sh`：

```bash
bash build.sh
```

默认会构建出镜像：

```bash
dev-toolbox:latest
```

脚本内已经带上当前项目的默认构建参数：

- `BASE_IMAGE=debian:bookworm-slim`
- `NODE_VERSION=22.22.2`
- `BUN_VERSION=1.3.11`
- `UV_VERSION=0.11.3`
- `RUST_TOOLCHAIN_VERSION=1.94.1`
- `GO_VERSION=1.26.1`
- `STARSHIP_VERSION=1.24.2`
- `CLAUDE_CODE_VERSION=2.1.90`
- `CODEX_VERSION=0.118.0`

如果你本机出网需要代理，例如宿主机本地代理是 `http://127.0.0.1:1080`，直接这样执行即可：

```bash
http_proxy=http://127.0.0.1:1080 \
https_proxy=http://127.0.0.1:1080 \
bash build.sh
```

脚本会自动透传代理变量，并在检测到 `127.0.0.1` 或 `localhost` 代理时自动补 `--network=host`。

如果你不想用脚本，也可以直接手写 `docker build`：

```bash
docker build -t dev-toolbox:latest .
```

### 2. 运行容器

先安装宿主机命令：

```bash
bash install.sh
```

默认会安装：

```bash
~/.local/bin/sandbox
```

如果 `~/.local/bin` 还不在你的 shell `PATH` 里，安装脚本会把它追加到 `~/.zshrc` 和 `~/.bashrc`。当前 shell 需要重新打开，或者手动执行：

```bash
export PATH="$HOME/.local/bin:$PATH"
```

推荐直接使用仓库根目录的 `run.sh`：

```bash
bash run.sh
```

如果你想删除当前目录对应的旧容器并重建，使用：

```bash
bash run.sh --reset
```

安装后也可以直接使用：

```bash
sandbox

sandbox --reset
```

脚本会自动：

- 检测当前目录，并挂载到容器内 `/workspace`
- 根据当前目录绝对路径生成稳定唯一的容器名
- 如果同名容器已经在运行，直接 `docker exec -it` 进入
- 如果同名容器已存在但处于停止状态，自动 `start` 后进入
- 退出 shell 后容器保持运行，便于后续重复进入
- 运行时启用 `--network=host`
- 自动注入 `http://127.0.0.1:1080` 代理环境变量
- 优先复用宿主机已有的 Node / Rust / Claude Code / Codex 配置和缓存

启动后会直接进入 `zsh`，工作目录是 `/workspace`。

## Common Usage

### 挂载项目目录

进入某个项目目录后执行：

```bash
bash /path/to/devContainer/run.sh
```

这样容器里的 `/workspace` 就对应当前项目目录，并且同一个目录会稳定复用同一个容器。

### 查看工具版本

进入容器后可以直接检查：

```bash
python3 --version
node --version
bun --version
uv --version
rustc --version
go version
claude --version
codex --version
starship --version
```

### 使用 Claude Code 和 Codex

镜像里已经预装 `claude` 和 `codex` 命令。首次使用通常需要登录或注入认证信息。

进入容器后可直接执行：

```bash
claude
codex
```

如果你希望认证状态可以复用，建议挂载配置目录，见下面的持久化说明。

## Persistence And Auth

`run.sh` 不使用 `--rm`，同一路径会复用同一个容器。脚本会让容器保持运行，所以从交互 shell 里 `exit` 后，容器仍然会留在 `docker ps` 里。

如果你想手动清理某个项目对应的容器，可以执行：

```bash
docker rm -f <container-name>
```

如果你只想重建当前目录对应的容器，直接执行：

```bash
bash run.sh --reset
```

脚本还会优先挂载宿主机已有配置。存在才挂，不存在就跳过。当前包含：

- `~/.npm`、`~/.npmrc`
- `~/.cargo`、`~/.rustup`
- `~/.claude`
- `~/.codex`
- `~/.config/claude*`
- `~/.config/codex*`
- `~/.config/Codex*`

这样容器会优先复用 host 上的包缓存、认证状态和 CLI 配置，而不是在容器里重新初始化一套。

## Proxy Notes

### 为什么构建时常要加 `--network=host`

如果代理地址是 `127.0.0.1:1080` 或 `localhost:1080`，对于 `docker build` 和 `docker run` 来说，容器里的 `127.0.0.1` 默认不是宿主机，所以需要额外处理。

构建阶段常见做法：

```bash
docker build \
  --network=host \
  --build-arg https_proxy=http://127.0.0.1:1080 \
  -t dev-toolbox .
```

运行阶段推荐直接用 `bash run.sh`。脚本会固定使用 `--network=host`，并自动注入：

```bash
http_proxy=http://127.0.0.1:1080
https_proxy=http://127.0.0.1:1080
HTTP_PROXY=http://127.0.0.1:1080
HTTPS_PROXY=http://127.0.0.1:1080
```

`no_proxy` / `NO_PROXY` 会优先继承宿主机的值；如果宿主机没有设置，脚本默认使用 `localhost,127.0.0.1,::1`。

如果你的代理不是宿主机本地地址，而是局域网或远端代理，例如 `http://192.168.1.10:7890`，通常不需要 `--network=host`。

### Debian 软件源

Dockerfile 会把 Debian 12 软件源切换到腾讯云镜像：

- `https://mirrors.cloud.tencent.com/debian/`
- `https://mirrors.cloud.tencent.com/debian-security/`

这样在中国大陆网络下通常更稳定。由于 `debian:bookworm-slim` 在首次安装前缺少证书，构建时会先完成一轮 `ca-certificates` 引导安装，再切换到腾讯云源。

## Dev Container

仓库已经包含 [.devcontainer/devcontainer.json](/home/yang/dev/devContainer/.devcontainer/devcontainer.json)，可以直接被 VS Code 或 Cursor 使用。

典型用法：

1. 用 VS Code / Cursor 打开仓库目录。
2. 选择“Reopen in Container”。
3. 编辑器会使用同一个 [Dockerfile](/home/yang/dev/devContainer/Dockerfile) 构建环境。

这个 devcontainer 会：

- 使用仓库根目录的 Dockerfile
- 默认用户设置为 `dev`
- 工作目录设置为 `/workspace`
- 自动把本机常见代理环境变量传入 build args

## Verification

### 一键构建并做 smoke test

```bash
bash scripts/test-image.sh
```

这个脚本会：

- 构建镜像
- 必要时自动补 `--network=host`
- 启动容器执行基础验证

如果你只想构建、不做验证，使用：

```bash
bash build.sh
```

如果你只想验证 `run.sh` 的参数与挂载生成逻辑，使用：

```bash
bash scripts/test-run.sh
```

### 容器内验证工具

[scripts/verify-tools.sh](/home/yang/dev/devContainer/scripts/verify-tools.sh) 会检查：

- 关键工具是否存在
- 语言运行时版本是否可用
- Rust 的 `rsproxy.cn` 配置是否生效
- `cargo build`、`uv venv`、`npm create vite` 等基本链路是否正常

## Build Args

Dockerfile 支持以下常用构建参数：

- `BASE_IMAGE`
- `NODE_VERSION`
- `BUN_VERSION`
- `UV_VERSION`
- `RUST_TOOLCHAIN_VERSION`
- `GO_VERSION`
- `STARSHIP_VERSION`
- `CLAUDE_CODE_VERSION`
- `CODEX_VERSION`
- `http_proxy`
- `https_proxy`
- `HTTP_PROXY`
- `HTTPS_PROXY`
- `no_proxy`
- `NO_PROXY`

示例：

```bash
IMAGE_TAG=dev-toolbox:dev \
GO_VERSION=1.26.1 \
bash build.sh
```

## Included Toolchains

当前镜像主要包含：

- Python 3
- Node.js
- Bun
- uv
- Rust + cargo + rustup
- Go
- `git` / `gh`
- `grep` / `find` / `sed`
- `rg` / `fd`
- `jq` / `fzf`
- `Claude Code`
- `Codex`
- `zsh` + `starship`
