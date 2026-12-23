.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    mov r0, #11
    mov r1, #0
    mov r2, #8
    mov r3, #0
    mov r7, #67
    svc #0
    pop {r4-r11, pc}
