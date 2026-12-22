.arm
.syntax unified
.global _start
_start:
    adr r0, path
    mov r1, #0x241
    mov r2, #0x1a4
    mov r7, #5
    svc #0
    mov r4, r0
    mov r0, r4
    adr r1, msg
    mov r2, #msg_len
    mov r7, #4
    svc #0
    mov r0, r4
    mov r7, #6
    svc #0
    mov r0, #0
    mov r7, #1
    svc #0
.balign 4
path:
    .asciz "/data/chrome/direct.txt"
msg:
    .ascii "DIRECT_WRITE_OK\n"
.equ msg_len, . - msg
