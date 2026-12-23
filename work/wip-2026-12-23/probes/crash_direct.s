.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    mov r0, #4
    mov r1, #1
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #172
    svc #0
    udf #0
