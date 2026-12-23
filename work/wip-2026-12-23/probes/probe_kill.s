.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    mov r0, #1
    mov r1, #0
    mov r7, #37
    svc #0
    pop {r4-r11, pc}
