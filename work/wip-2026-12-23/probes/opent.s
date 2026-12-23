.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    mvn r0, #0x63           @ AT_FDCWD
    adr r1, path
    mov r2, #0              @ O_RDONLY
    mov r3, #0
    mov r7, #322            @ openat
    svc #0
    pop {r4-r11, pc}
.balign 4
path:
    .asciz "/lib/libc.so.6"
