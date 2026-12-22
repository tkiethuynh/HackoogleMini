.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    mov r7, #20
    svc #0
    mov r4, r0
    mov r0, r4
    mov r1, #3
    mov r7, #37
    svc #0
    mov r0, #0
    pop {r4-r11, pc}
