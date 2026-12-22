.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    mov r0, #-100
    adr r1, path
    mov r2, #0x241
    mov r3, #0x1a4
    mov r7, #322
    svc #0
    pop {r4-r11, pc}
.balign 4
path:
    .asciz "/data/chrome/openat.txt"
