.arm
.syntax unified
.global _start
_start:
    mov r0, #4
    mov r1, #1
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #172
    svc #0
    adr r1, act
    mov r0, #15
    mov r2, #0
    mov r3, #8
    mov r7, #174
    svc #0
    mov r0, #0
    ldr r0, [r0]
.balign 4
act:
    .word 1
    .word 0
    .word 0
    .word 0
    .word 0
