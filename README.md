# KasmOS Dev

Custom KasmOS workspace with Visual Studio Code, Grok Build, Claude Code, Claude Desktop, Go, Rust, Node.js, Docker, the Cloudflare Zero Trust client, and Prism Download Manager.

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
| Grok Build | 3.36.4 desktop app, plus the `grok` CLI 2.0.25 |
| Claude Code | 2.1.358 |
| Claude Desktop | 20.3155.1 |
| Go | 1.27.5 |
| Rust | 1.101.0 |
| Node.js | 26.15.1 LTS, with npm 11.21.3 |
| Docker Engine | 29.10.2, Compose v5.8.1, Buildx |
| Cloudflare Zero Trust | Cloudflare One Client / WARP 2026.9.3927.0 |
| Prism Download Manager | 1.4.4, with its Google Chrome extension |

Grok Build, Grok Build CLI, Claude Desktop, Cloudflare One Client, Visual Studio Code, Claude Code, and Prism have desktop launchers. Grok Build is the Cursor desktop app, launched with `--no-sandbox`.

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
   - Docker Run Config is `{"privileged":true,"mounts":[{"Type":"bind","Source":"/mnt/HDD1/shared","Target":"/shared"}]}`
   - Cores and memory match the target machine
   - The workspace is assigned to the intended group

Kasm reads these files from the registry URL:

- [`versions.txt`](https://raw.githubusercontent.com/izetmolla/kasm-os/main/versions.txt)
- [`1.1/list.json`](https://raw.githubusercontent.com/izetmolla/kasm-os/main/1.1/list.json)
- [`1.1/icons/kasmos-dev.png`](https://raw.githubusercontent.com/izetmolla/kasm-os/main/1.1/icons/kasmos-dev.png)

The source workspace definition is [`workspaces/kasmos-dev/workspace.json`](workspaces/kasmos-dev/workspace.json). Kasm 1.16 and later use registry schema 1.1.

`"privileged":true` is required. Docker inside the workspace and the Cloudflare Zero Trust tunnel both need it.

### Shared folder

The workspace mounts `/mnt/HDD1/shared` from the Kasm agent at `/shared`, with a **Shared** shortcut on the desktop. Everyone who can launch the workspace shares this folder.

The folder must exist on the agent, or the session will not start. Create it, and let `kasm-user` (uid 1000) write to it:

```bash
sudo mkdir -p /mnt/HDD1/shared
sudo chown 1000:1000 /mnt/HDD1/shared
```

When Kasm itself runs in a container, as in [`docker-compose.yaml`](docker-compose.yaml), that container must also mount `/mnt/HDD1/shared` at the same path.

To use another folder, change `Source` in the Docker Run Config. To go without one, remove `mounts`.

Updating the registry does not change workspaces that are already installed. Edit their Docker Run Config by hand.

### Manual workspace

1. Sign in to Kasm as an administrator.
2. Open **Workspaces** and click **Add Workspace**.
3. Set these fields:

| Field | Value |
| --- | --- |
| Workspace Type | Container |
| Friendly Name | `KasmOS Dev` |
| Description | KasmOS desktop with Visual Studio Code, Grok Build, Claude Code, Claude Desktop, Go, Rust, Node.js, Docker, Cloudflare Zero Trust, and Prism Download Manager. |
| Enabled | True |
| Docker Image | `izetmolla/kasmos-dev:1.19.0` |
| Docker Registry | `https://index.docker.io/v1/` |
| Cores | Agent host CPU count. This lab uses `8`. |
| Memory (MB) | Agent host RAM in MB. This lab uses `31968`. |
| GPU Count | `0` |
| CPU Allocation Method | Inherit |
| Persistent Profile Path | `/profiles/kasmos-dev/{username}/` |
| Docker Run Config Override (JSON) | `{"privileged":true,"mounts":[{"Type":"bind","Source":"/mnt/HDD1/shared","Target":"/shared"}]}` |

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
cursor --version
grok --version
```

`kasm-user` is in the `docker` group and has passwordless `sudo`.

Cloudflare Zero Trust is installed, but the session is not enrolled. Enroll with your team name:

```bash
warp-cli registration new <your-team-name>
warp-cli connect
```

Or open **Cloudflare One Client** on the desktop and choose **Zero Trust security**.

Open **Grok Build** from the desktop and sign in. From a terminal, `cursor .` opens the current folder and `grok` starts the terminal agent. In a remote session, sign in with `grok login --device-auth`.

[Prism](https://prismdl.site/) handles downloads from Google Chrome. Chrome installs the Prism extension from the Chrome Web Store on first start, through the managed policy in [`kasmos-dev/prism-extension-policy.json`](kasmos-dev/prism-extension-policy.json). This needs internet access. The extension can be turned off in `chrome://extensions`, but not removed there.

Persistent profiles created before Prism was added do not get its desktop icon. Prism is still in the application menu. To add the icon, run:

```bash
cp /home/kasm-default-profile/Desktop/prism.desktop ~/Desktop/
```

## Build and publish

[`run.sh`](run.sh) builds the image with this machine's Docker and publishes it to Docker Hub as `izetmolla/kasmos-dev:1.19.0` and `izetmolla/kasmos-dev:latest`.

```bash
docker login
./run.sh
```

To build or push separately:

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
- [`kasmos-dev/prism-extension-policy.json`](kasmos-dev/prism-extension-policy.json)
- [`kasmos-dev/register.sql`](kasmos-dev/register.sql)

## This lab

- Kasm UI: `https://192.168.200.30` and `https://home-lab.izetmolla.com`
- Agent capacity: 8 CPUs, 33517297664 bytes RAM
- Workspace `KasmOS Dev` uses those full totals, privileged mode, persistent profile `/profiles/kasmos-dev/{username}/`, and the shared folder `/mnt/HDD1/shared`
