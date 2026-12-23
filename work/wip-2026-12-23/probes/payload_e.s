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
    ldr r0, =0x11ff00
    mov r1, #0x1234
    str r1, [r0]
    ldr r0, =0x11f000
    str r1, [r0]
    ldr r0, =0x110000
    str r1, [r0]
    adr r0, ts60
    mov r1, #0
    mov r7, #162
    svc #0
    b .
.balign 4
ts60:
    .word 60
    .word 0
act:
    .word 1
    .word 0
    .word 0
    .word 0
    .word 0
