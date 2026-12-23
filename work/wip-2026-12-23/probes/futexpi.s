.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    sub sp, sp, #8
    mov r0, #0              @ dummy uaddr = NULL -> EFAULT if permitted
    mov r1, #6              @ FUTEX_LOCK_PI
    mov r2, #0
    mov r3, #0
    mov r5, #0
    str r5, [sp, #0]
    str r5, [sp, #4]
    mov r7, #240            @ futex
    svc #0
    add sp, sp, #8
    pop {r4-r11, pc}
