.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    sub sp, sp, #8
    adr r0, ts
    mov r1, #0
    mov r7, #162
    svc #0
    add sp, sp, #8
    pop {r4-r11,pc}
.balign 4
ts:
    .word 0
    .word 0
