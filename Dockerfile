FROM debian:bookworm-slim

# Override at build time: --build-arg DEV_PASSWORD=yourpass
# Or set DEV_PASSWORD under build.args in docker-compose.yml.
# After changing, rebuild: docker compose build && docker compose up -d --force-recreate
ARG DEV_PASSWORD=arm64dev

# ── Toolchain + editor + SSH ───────────────────────────────────────────────────
RUN apt-get update && apt-get install -y --no-install-recommends \
    # Core assembly toolchain
    binutils \
    gcc \
    libc6-dev \
    make \
    cmake \
    # Debugger:
    # Swap 'gdb-minimal' for 'gdb' if you need TUI, Python scripting, or full
    # GDB features (+~15 MB). Change the package name on the next line only.
    gdb-minimal \
    # Cross-arch emulation (userspace only — runs foreign-arch ELF binaries):
    # Swap 'qemu-user' for 'qemu-user-static' if you plan to use binfmt_misc
    # or chroot into a foreign-arch rootfs (+~20 MB).
    qemu-user \
    # curl and git are needed to fetch the Neovim release tarball and LazyVim starter.
    # The apt 'neovim' package on bookworm is v0.7.2, which is too old for LazyVim
    # (requires ≥ 0.9). We install the official release binary below instead.
    curl \
    git \
    # SSH server + privilege escalation
    openssh-server \
    sudo \
    # Fallback editor
    nano \
    # Misc utilities
    ca-certificates \
    file \
    && apt-get clean \
    && rm -rf \
        /var/lib/apt/lists/* \
        /usr/share/doc/* \
        /usr/share/man/* \
        /var/cache/apt/* \
        /tmp/*

# ── dev user (UID/GID 1000 — matches the default first user on most Linux distros) ──
RUN groupadd -g 1000 dev \
    && useradd -m -u 1000 -g 1000 -s /bin/bash dev \
    && echo "dev:${DEV_PASSWORD}" | chpasswd \
    # Passwordless sudo — appropriate for a throwaway dev container.
    && echo "dev ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/dev \
    && chmod 0440 /etc/sudoers.d/dev

# ── SSH configuration ──────────────────────────────────────────────────────────
RUN mkdir -p /var/run/sshd \
    && sed -i 's/#PasswordAuthentication yes/PasswordAuthentication yes/' /etc/ssh/sshd_config \
    && sed -i 's/#PermitRootLogin prohibit-password/PermitRootLogin no/' /etc/ssh/sshd_config \
    && echo "PermitRootLogin no" >> /etc/ssh/sshd_config \
    && echo "PasswordAuthentication yes" >> /etc/ssh/sshd_config

# ── Neovim — official arm64 release binary (LazyVim requires ≥ 0.9) ───────────
# To upgrade: change the NVIM_VERSION build arg or the tag below.
ARG NVIM_VERSION=v0.12.3
RUN curl -fsSL \
        "https://github.com/neovim/neovim/releases/download/${NVIM_VERSION}/nvim-linux-arm64.tar.gz" \
        | tar -xz -C /usr/local --strip-components=1 \
    && nvim --version | head -1

# ── LazyVim bootstrap (starter config only; plugins lazy-load on first nvim) ──
RUN git clone --depth=1 https://github.com/LazyVim/starter /home/dev/.config/nvim \
    && rm -rf /home/dev/.config/nvim/.git \
    && chown -R dev:dev /home/dev/.config

# ── Work directory (bind-mount root; CMake layout: src/ and build/ live here) ─
RUN mkdir -p /work && chown dev:dev /work
WORKDIR /work

COPY entrypoint.sh /entrypoint.sh
RUN chmod +x /entrypoint.sh

EXPOSE 22

ENTRYPOINT ["/entrypoint.sh"]
