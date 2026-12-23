.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    mov r0, #0
    mov r1, #0
    mov r2, #0
    mov r3, #0
    mov r7, #196
    svc #0
    pop {r4-r11, pc}
