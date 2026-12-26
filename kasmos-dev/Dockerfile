FROM kasmweb/kasmos-desktop:1.19.0-rolling-weekly

USER root

ENV HOME=/home/kasm-default-profile
ENV STARTUPDIR=/dockerstartup
ENV RUSTUP_HOME=/usr/local/rustup
ENV CARGO_HOME=/usr/local/cargo
ENV GOPATH=/home/kasm-user/go
ENV PATH="/usr/local/go/bin:/usr/local/cargo/bin:/home/kasm-user/go/bin:${PATH}"
WORKDIR $HOME

ARG GO_VERSION=1.27.5
ARG GO_SHA256=174b28eaedab04ef98bf14ee72d24122d14f66fcde618c76028b61d9f88fff91
ARG NODE_VERSION=26.15.1
ARG NODE_SHA256=1866b4e5a0116e006cdffd40c32980429760613406df18fa5e8900efd0a662cd
ARG ANTHROPIC_APT_FINGERPRINT=31DDDE24DDFAB679F42D7BD2BAA929FF1A7ECACE

######### Customize Container Here ###########

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        gnupg \
        build-essential \
        pkg-config \
        libssl-dev \
        gnome-keyring \
    && install -d -m 0755 /etc/apt/keyrings /usr/share/keyrings \
    && curl -4fsSL https://downloads.claude.ai/keys/claude-code.asc -o /etc/apt/keyrings/claude-code.asc \
    && gpg --show-keys /etc/apt/keyrings/claude-code.asc | grep -F "${ANTHROPIC_APT_FINGERPRINT}" \
    && echo "deb [signed-by=/etc/apt/keyrings/claude-code.asc] https://downloads.claude.ai/claude-code/apt/latest latest main" \
        > /etc/apt/sources.list.d/claude-code.list \
    && curl -4fsSL https://downloads.claude.ai/claude-desktop/key.asc -o /usr/share/keyrings/claude-desktop-archive-keyring.asc \
    && gpg --show-keys /usr/share/keyrings/claude-desktop-archive-keyring.asc | grep -F "${ANTHROPIC_APT_FINGERPRINT}" \
    && echo "deb [arch=amd64,arm64 signed-by=/usr/share/keyrings/claude-desktop-archive-keyring.asc] https://downloads.claude.ai/claude-desktop/apt/stable stable main" \
        > /etc/apt/sources.list.d/claude-desktop.list \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        claude-code \
        claude-desktop \
    && curl -4fsSL "https://go.dev/dl/go${GO_VERSION}.linux-amd64.tar.gz" -o /tmp/go.tgz \
    && echo "${GO_SHA256}  /tmp/go.tgz" | sha256sum -c - \
    && rm -rf /usr/local/go \
    && tar -C /usr/local -xzf /tmp/go.tgz \
    && rm -f /tmp/go.tgz \
    && curl -4 --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs \
        | sh -s -- -y --no-modify-path --profile default \
    && chmod -R a+rwX /usr/local/rustup /usr/local/cargo \
    && printf '%s\n' \
        'export PATH="/usr/local/go/bin:/usr/local/cargo/bin:$HOME/go/bin:$HOME/.cargo/bin:$PATH"' \
        'export RUSTUP_HOME=/usr/local/rustup' \
        'export CARGO_HOME=/usr/local/cargo' \
        > /etc/profile.d/kasmos-dev.sh \
    && chmod 644 /etc/profile.d/kasmos-dev.sh \
    && printf '%s\n' \
        'PATH="/usr/local/go/bin:/usr/local/cargo/bin:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"' \
        > /etc/environment \
    && mkdir -p "$HOME/Desktop" "$HOME/.vscode/extensions" \
    && printf '%s\n' '[]' > "$HOME/.vscode/extensions/extensions.json" \
    && chown -R 1000:0 "$HOME/.vscode" \
    && printf '%s\n' \
        '[Desktop Entry]' \
        'Version=1.0' \
        'Type=Application' \
        'Name=Claude Code' \
        'Comment=Claude Code CLI' \
        'Exec=io.elementary.terminal -e claude' \
        'Icon=utilities-terminal' \
        'Terminal=false' \
        'Categories=Development;' \
        > "$HOME/Desktop/claude-code.desktop" \
    && printf '%s\n' \
        '[Desktop Entry]' \
        'Version=1.0' \
        'Type=Application' \
        'Name=Visual Studio Code' \
        'Comment=Code Editing. Redefined.' \
        'Exec=/usr/share/code/code --no-sandbox %F' \
        'Icon=/usr/share/icons/hicolor/apps/vscode.svg' \
        'Terminal=false' \
        'Categories=Development;IDE;' \
        > "$HOME/Desktop/code.desktop" \
    && if [ -f /usr/share/applications/claude-desktop.desktop ]; then \
         sed 's|^Exec=claude-desktop|Exec=claude-desktop --no-sandbox|' /usr/share/applications/claude-desktop.desktop \
           > "$HOME/Desktop/claude-desktop.desktop"; \
       else \
         printf '%s\n' \
           '[Desktop Entry]' \
           'Version=1.0' \
           'Type=Application' \
           'Name=Claude' \
           'Comment=Claude Desktop' \
           'Exec=claude-desktop --no-sandbox' \
           'Icon=claude-desktop' \
           'Terminal=false' \
           'Categories=Development;' \
           > "$HOME/Desktop/claude-desktop.desktop"; \
       fi \
    && chmod +x "$HOME/Desktop/"*.desktop \
    && chown -R 1000:0 "$HOME/Desktop" \
    && printf '%s\n' \
        '#!/bin/sh' \
        'exec /usr/bin/claude-desktop --no-sandbox "$@"' \
        > /usr/local/bin/claude-desktop-kasm \
    && chmod 755 /usr/local/bin/claude-desktop-kasm \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/* /var/tmp/* /tmp/*

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        gnupg \
        libatomic1 \
        fuse-overlayfs \
        iptables \
        kmod \
        sudo \
        uidmap \
    && curl -4fsSL "https://nodejs.org/dist/v${NODE_VERSION}/node-v${NODE_VERSION}-linux-x64.tar.gz" -o /tmp/node.tgz \
    && echo "${NODE_SHA256}  /tmp/node.tgz" | sha256sum -c - \
    && tar -C /usr/local --strip-components=1 -xzf /tmp/node.tgz \
    && rm -f /tmp/node.tgz \
    && install -m 0755 -d /etc/apt/keyrings \
    && curl -4fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc \
    && chmod a+r /etc/apt/keyrings/docker.asc \
    && echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/debian bookworm stable" \
        > /etc/apt/sources.list.d/docker.list \
    && curl -4fsSL https://pkg.cloudflareclient.com/pubkey.gpg | gpg --yes --dearmor --output /usr/share/keyrings/cloudflare-warp-archive-keyring.gpg \
    && echo "deb [signed-by=/usr/share/keyrings/cloudflare-warp-archive-keyring.gpg] https://pkg.cloudflareclient.com/ bookworm main" \
        > /etc/apt/sources.list.d/cloudflare-client.list \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        docker-ce \
        docker-ce-cli \
        containerd.io \
        docker-buildx-plugin \
        docker-compose-plugin \
        cloudflare-warp \
    && usermod -aG docker kasm-user \
    && echo 'kasm-user ALL=(ALL) NOPASSWD: ALL' > /etc/sudoers.d/kasm-user \
    && chmod 0440 /etc/sudoers.d/kasm-user \
    && mkdir -p /etc/docker "$HOME/Desktop" \
    && node --version \
    && npm --version \
    && docker --version \
    && command -v warp-cli \
    && command -v warp-svc \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/* /var/tmp/* /tmp/*

COPY cloudflare-warp.desktop /usr/share/applications/com.cloudflare.WarpTaskbar.desktop
COPY cloudflare-warp.desktop /home/kasm-default-profile/Desktop/cloudflare-warp.desktop
COPY grok-build.desktop /usr/share/applications/grok-build.desktop
COPY grok-build.desktop /home/kasm-default-profile/Desktop/grok-build.desktop
COPY grok-cli.desktop /home/kasm-default-profile/Desktop/grok-cli.desktop
RUN chmod 644 /usr/share/applications/com.cloudflare.WarpTaskbar.desktop \
    && chmod 644 /usr/share/applications/grok-build.desktop \
    && chmod +x /home/kasm-default-profile/Desktop/cloudflare-warp.desktop \
        /home/kasm-default-profile/Desktop/grok-build.desktop \
        /home/kasm-default-profile/Desktop/grok-cli.desktop \
    && chown -R 1000:0 /home/kasm-default-profile/Desktop

RUN apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        ca-certificates \
        curl \
        gnupg \
    && install -d -m 0755 /etc/apt/keyrings \
    && curl -4fsSL https://downloads.cursor.com/keys/anysphere.asc | gpg --dearmor -o /etc/apt/keyrings/cursor.gpg \
    && chmod a+r /etc/apt/keyrings/cursor.gpg \
    && echo "deb [arch=amd64 signed-by=/etc/apt/keyrings/cursor.gpg] https://downloads.cursor.com/aptrepo stable main" \
        > /etc/apt/sources.list.d/cursor.list \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends cursor \
    && sed -i \
        -e 's|^Exec=/usr/share/cursor/cursor %F|Exec=/usr/share/cursor/cursor --no-sandbox %F|' \
        -e 's|^Exec=/usr/share/cursor/cursor --new-window %F|Exec=/usr/share/cursor/cursor --no-sandbox --new-window %F|' \
        /usr/share/applications/cursor.desktop \
    && sed -i 's|^Exec=/usr/share/cursor/cursor --open-url %U|Exec=/usr/share/cursor/cursor --no-sandbox --open-url %U|' \
        /usr/share/applications/cursor-url-handler.desktop \
    && HOME=/tmp/grok-install GROK_HOME=/tmp/grok-install/.grok \
        bash -c 'curl -4fsSL https://x.ai/cli/unified/install.sh | bash' \
    && install -m 0755 "$(readlink -f /tmp/grok-install/.grok/bin/grok)" /usr/local/bin/grok \
    && rm -rf /tmp/grok-install \
    && command -v cursor \
    && command -v grok-build \
    && grok --version \
    && su -s /bin/bash kasm-user -c 'HOME=/tmp/cursor-version cursor --version' \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/* /var/tmp/* /tmp/*

# Prism Download Manager. The .deb registers its Chrome native messaging host, and
# the managed policy makes Chrome install the extension from the Chrome Web Store.
ARG PRISM_VERSION=1.4.4
ARG PRISM_SHA256=31589b9c5cfb40ff5018dada842769b7fa38751a9c4606277cc040b1578b587b
RUN curl -4fsSL "https://github.com/FortoGraphy/prism-download-manager/releases/download/v${PRISM_VERSION}/Prism_${PRISM_VERSION}_amd64.deb" -o /tmp/prism.deb \
    && echo "${PRISM_SHA256}  /tmp/prism.deb" | sha256sum -c - \
    && apt-get update \
    && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends /tmp/prism.deb \
    && test -f /etc/opt/chrome/native-messaging-hosts/dev.prism.host.json \
    && install -m 0755 -o 1000 -g 0 /usr/share/applications/Prism.desktop /home/kasm-default-profile/Desktop/prism.desktop \
    && apt-get clean \
    && rm -rf /var/lib/apt/lists/* /var/tmp/* /tmp/*
COPY prism-extension-policy.json /etc/opt/chrome/policies/managed/prism-extension.json
RUN chmod 644 /etc/opt/chrome/policies/managed/prism-extension.json

COPY daemon.json /etc/docker/daemon.json
COPY custom_startup.sh /dockerstartup/custom_startup.sh
COPY kasm_post_run_root.sh /dockerstartup/kasm_post_run_root.sh
RUN chmod 755 /dockerstartup/custom_startup.sh /dockerstartup/kasm_post_run_root.sh

USER 1000
ENV HOME=/home/kasm-default-profile
RUN code --install-extension anthropic.claude-code --no-sandbox \
    || (curl -4fsSL -o /tmp/claude-code.vsix \
          -H "Accept: application/octet-stream" \
          "https://marketplace.visualstudio.com/_apis/public/gallery/publishers/anthropic/vsextensions/claude-code/latest/vspackage" \
        && code --install-extension /tmp/claude-code.vsix --no-sandbox)

USER root
RUN sed -i 's|^Exec=claude-desktop|Exec=claude-desktop --no-sandbox|' /usr/share/applications/com.anthropic.Claude.desktop \
    && cp /usr/share/applications/com.anthropic.Claude.desktop /home/kasm-default-profile/Desktop/claude-desktop.desktop \
    && chmod +x /home/kasm-default-profile/Desktop/claude-desktop.desktop \
    && chown -R 1000:0 /home/kasm-default-profile \
    && if [ -x "$STARTUPDIR/set_user_permission.sh" ]; then "$STARTUPDIR/set_user_permission.sh" /home/kasm-default-profile; fi

ENV HOME=/home/kasm-user
WORKDIR $HOME
USER 1000
