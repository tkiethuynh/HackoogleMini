.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    sub sp, sp, #32
    mov r0, #0
    mov r1, #4
    mov r2, #0
    mov r3, sp
    mov r7, #369
    svc #0
    ldr r0, [sp]
    add sp, sp, #32
    pop {r4-r11, pc}
