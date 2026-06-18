# arm64-asm dev container

Lightweight ARM64 Linux Docker container for assembly development.
SSH-accessible, LazyVim (Neovim v0.12.3), gdb-minimal, binutils, gcc, cmake, qemu-user.

> **Note:** Neovim is installed from the official arm64 release binary, not the Debian apt
> package (`apt` ships v0.7.2 on bookworm, which is too old for LazyVim). The version is
> controlled by the `NVIM_VERSION` build arg in the Dockerfile.

## Layout

```
arm64-asm/
├── Dockerfile
├── docker-compose.yml
├── entrypoint.sh
├── .dockerignore
├── src/          ← assembly / C sources  (/work/src inside container)
└── build/        ← cmake / ld output     (/work/build inside container)
```

## Build and run

```sh
docker compose build
docker compose up -d
```

## SSH in

```sh
ssh -p 2222 dev@127.0.0.1
# password: arm64dev  (or whatever you set in docker-compose.yml)
```

Add to `~/.ssh/config` for convenience:

```
Host arm64-asm
    HostName 127.0.0.1
    Port 2222
    User dev
```

Then just: `ssh arm64-asm`

## Change the password

Edit `DEV_PASSWORD` in `docker-compose.yml`, then:

```sh
docker compose build && docker compose up -d --force-recreate
```

## Verify the toolchain (first boot drops src/hello.s)

```sh
cd /work/src
as  -o ../build/hello.o hello.s
ld  -o ../build/hello   ../build/hello.o
../build/hello
# Hello, ARM64!
```

## Debug with gdb

The `gdb-minimal` package installs the binary as `gdb` (not `gdb-minimal`).

```sh
gdb /work/build/hello
(gdb) break _start
(gdb) run
(gdb) info registers
(gdb) si          # step one instruction
```

## CMake workflow

```sh
# host machine — edit sources in ./src
# container — build out-of-tree
cd /work
cmake -S src -B build
cmake --build build
```

## Stop / remove

```sh
docker compose down        # stop and remove container (image kept)
docker compose down --rmi local   # also remove the image
```

## Swap options (edit Dockerfile, then rebuild)

| What to change | How |
|---|---|
| Full gdb instead of gdb-minimal | Replace `gdb-minimal` with `gdb` in the apt install block |
| qemu-user-static (binfmt/chroot use) | Replace `qemu-user` with `qemu-user-static` in the apt install block |
| Upgrade Neovim | Change the `NVIM_VERSION` build arg (e.g. `ARG NVIM_VERSION=v0.12.3`) |
