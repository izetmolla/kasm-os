# KasmOS Dev

Custom KasmOS workspace with Visual Studio Code, Claude Code, Claude Desktop, Go, Rust, Node.js, Docker, and the Cloudflare Zero Trust client.

Repository: [https://github.com/izetmolla/kasm-os](https://github.com/izetmolla/kasm-os)

Published image: `izetmolla/kasmos-dev:1.19.0`

Workspace Registry URL:

```
https://raw.githubusercontent.com/izetmolla/kasm-os/main/
```

This workspace is built for Kasm 1.19.x on `amd64`.

## What is installed

| Tool | Version in this build |
| --- | --- |
| Base image | `kasmweb/kasmos-desktop:1.19.0-rolling-weekly` |
| Visual Studio Code | 1.151.1, with extension `anthropic.claude-code` |
| Claude Code | 2.1.358 |
| Claude Desktop | 20.3155.1 |
| Go | 1.27.5 |
| Rust | 1.101.0 |
| Node.js | 26.15.1 LTS, with npm 11.21.3 |
| Docker Engine | 29.10.2, Compose v5.8.1, Buildx |
| Cloudflare Zero Trust | Cloudflare One Client / WARP 2026.9.3927.0 |

Claude Desktop, Cloudflare One Client, Visual Studio Code, and Claude Code have desktop launchers.

## Install on another Kasm instance

Use either the Workspace Registry or a manual workspace. Both methods pull `izetmolla/kasmos-dev:1.19.0` from Docker Hub.

### Workspace Registry

This repository is a Kasm Workspace Registry that can be loaded from GitHub raw files. No GitHub Pages site is required.

1. Sign in to Kasm as an administrator.
2. Open **Workspaces**.
3. Click **Workspace Registry**.
4. Click **Add new**.
5. Paste this URL, including the trailing slash:

```
https://raw.githubusercontent.com/izetmolla/kasm-os/main/
```

6. Open **KasmOS Dev**, review the JSON, then click **Install**.
7. After install, edit the workspace and confirm:
   - Docker Run Config is `{"privileged":true}`
   - Cores and memory match the target machine
   - The workspace is assigned to the intended group

Kasm reads these files from the registry URL:

- [`versions.txt`](https://raw.githubusercontent.com/izetmolla/kasm-os/main/versions.txt)
- [`1.1/list.json`](https://raw.githubusercontent.com/izetmolla/kasm-os/main/1.1/list.json)
- [`1.1/icons/kasmos-dev.png`](https://raw.githubusercontent.com/izetmolla/kasm-os/main/1.1/icons/kasmos-dev.png)

The source workspace definition is [`workspaces/kasmos-dev/workspace.json`](workspaces/kasmos-dev/workspace.json). Kasm 1.16 and later use registry schema 1.1.

`{"privileged":true}` is required. Docker inside the workspace and the Cloudflare Zero Trust tunnel both need it.

### Manual workspace

1. Sign in to Kasm as an administrator.
2. Open **Workspaces** and click **Add Workspace**.
3. Set these fields:

| Field | Value |
| --- | --- |
| Workspace Type | Container |
| Friendly Name | `KasmOS Dev` |
| Description | KasmOS desktop with Visual Studio Code, Claude Code, Claude Desktop, Go, Rust, Node.js, Docker, and Cloudflare Zero Trust. |
| Enabled | True |
| Docker Image | `izetmolla/kasmos-dev:1.19.0` |
| Docker Registry | `https://index.docker.io/v1/` |
| Cores | Agent host CPU count. This lab uses `8`. |
| Memory (MB) | Agent host RAM in MB. This lab uses `31968`. |
| GPU Count | `0` |
| CPU Allocation Method | Inherit |
| Persistent Profile Path | `/profiles/kasmos-dev/{username}/` |
| Docker Run Config Override (JSON) | `{"privileged":true}` |

4. Save the workspace.
5. Assign it to a group under **Access Management > Groups**.
6. Launch **KasmOS Dev** from the user dashboard.

Kasm has no unlimited CPU or memory setting. To share the whole machine, set **Cores** and **Memory** to the Docker agent totals shown under **Infrastructure > Docker Agents**.

## Use the tools

Open a terminal in the session:

```bash
node --version
npm --version
go version
rustc --version
cargo --version
docker version
docker compose version
warp-cli --version
claude --version
```

`kasm-user` is in the `docker` group and has passwordless `sudo`.

Cloudflare Zero Trust is installed, but the session is not enrolled. Enroll with your team name:

```bash
warp-cli registration new <your-team-name>
warp-cli connect
```

Or open **Cloudflare One Client** on the desktop and choose **Zero Trust security**.

## Build and publish

[`run.sh`](run.sh) builds the image and publishes it to Docker Hub as `izetmolla/kasmos-dev:1.19.0` and `izetmolla/kasmos-dev:latest`.

The image must be built on the Kasm Docker daemon, not on the outer host Docker daemon. On this linuxserver Kasm install that daemon is inside the `kasm` container.

```bash
docker login
docker exec kasm docker login
./run.sh
```

From this lab workstation, run the same script against the Kasm host:

```bash
SSH_HOST=root@192.168.200.200 ./run.sh
```

Useful variants:

```bash
./run.sh build
./run.sh push
```

Keep the Kasm agent image prune mode off while the custom image is unregistered. Aggressive prune deletes local images that are not registered workspaces.

Source files:

- [`kasmos-dev/Dockerfile`](kasmos-dev/Dockerfile)
- [`kasmos-dev/custom_startup.sh`](kasmos-dev/custom_startup.sh)
- [`kasmos-dev/kasm_post_run_root.sh`](kasmos-dev/kasm_post_run_root.sh)
- [`kasmos-dev/daemon.json`](kasmos-dev/daemon.json)
- [`kasmos-dev/register.sql`](kasmos-dev/register.sql)

## This lab

- Kasm UI: `https://192.168.200.30` and `https://home-lab.izetmolla.com`
- Agent capacity: 8 CPUs, 33517297664 bytes RAM
- Workspace `KasmOS Dev` uses those full totals, privileged mode, and persistent profile `/profiles/kasmos-dev/{username}/`
