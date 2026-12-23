.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    mov r0, #3
    mov r1, #0
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #172
    svc #0
    pop {r4-r11, pc}
