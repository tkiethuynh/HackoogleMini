.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    sub sp, sp, #8
    adr r1, act
    mov r0, #15
    mov r2, #0
    mov r3, #8
    mov r7, #174
    svc #0
    add sp, sp, #8
    pop {r4-r11,pc}
.balign 4
act:
    .word 1
    .word 0
    .word 0
    .word 0
    .word 0
