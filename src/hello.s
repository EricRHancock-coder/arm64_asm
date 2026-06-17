// ARM64 Linux "Hello, ARM64!" — no libc, raw syscalls.
//
// Assemble and link:
//   as  -o ../build/hello.o hello.s
//   ld  -o ../build/hello   ../build/hello.o
//   ../build/hello
//
// Debug:
//   gdb-minimal ../build/hello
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
