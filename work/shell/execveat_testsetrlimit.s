.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    mov r0, #-100
    ldr r1, =path
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #387
    svc #0
    pop {r4-r11, pc}
.balign 4
path:
    .asciz "/data/chrome/testsetrlimit"
