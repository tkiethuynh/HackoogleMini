.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    mov r7, #20
    svc #0
    pop {r4-r11, pc}
