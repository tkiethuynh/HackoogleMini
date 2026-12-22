.arm
.syntax unified
.global _start
_start:
    mov r0, #15
    adr r1, name
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #172
    svc #0
    mov r0, #4
    mov r1, #1
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #172
    svc #0
    mov r0, #11
    adr r1, act
    mov r2, #0
    mov r3, #8
    mov r7, #67
    svc #0
    mov r0, #6
    adr r1, act
    mov r2, #0
    mov r3, #8
    mov r7, #67
    svc #0
    mov r7, #20
    svc #0
    mov r1, #11
    mov r7, #37
    svc #0
    mov r0, #0
    mov r7, #1
    svc #0
.balign 4
name:
    .asciz "TESTCOMM"
.balign 4
act:
    .word 0
    .word 0
    .word 0
    .word 0
    .word 0
