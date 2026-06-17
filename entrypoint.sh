#!/bin/bash
set -e

# Generate SSH host keys if they don't exist yet (first boot).
ssh-keygen -A

# Ensure /work is writable by dev. Top-level only to avoid slow recursive
# chown on large bind-mounted source trees.
chown dev:dev /work

# Seed a hello.s example if src/ is missing or empty so you can immediately
# verify that as/ld/gdb are working.
if [ -z "$(ls -A /work/src 2>/dev/null)" ]; then
    mkdir -p /work/src
    chown dev:dev /work/src
    cat > /work/src/hello.s << 'EOF'
// ARM64 Linux "Hello, ARM64!" — no libc, raw syscalls.
//
// Assemble and link:
//   as  -o ../build/hello.o hello.s
//   ld  -o ../build/hello   ../build/hello.o
//   ../build/hello
//
// Debug (the gdb-minimal package installs the binary as 'gdb'):
//   gdb ../build/hello
//     (gdb) break _start
//     (gdb) run
//     (gdb) info registers

.section .data
msg:    .ascii "Hello, ARM64!\n"
msglen = . - msg

.section .text
.global _start
_start:
    // write(1, msg, msglen)
    mov     x0, #1          // fd = stdout
    adr     x1, msg         // buf = &msg
    mov     x2, msglen      // count
    mov     x8, #64         // syscall: write
    svc     #0

    // exit(0)
    mov     x0, #0          // status = 0
    mov     x8, #93         // syscall: exit
    svc     #0
EOF
    chown dev:dev /work/src/hello.s
fi

# Ensure build/ exists so CMake / manual ld have somewhere to write.
if [ ! -d /work/build ]; then
    mkdir -p /work/build
    chown dev:dev /work/build
fi

# Run SSH daemon in the foreground so Docker can track the process.
# Logs go to stderr and are visible via: docker compose logs -f
exec /usr/sbin/sshd -D -e
