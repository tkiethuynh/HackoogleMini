.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    sub sp, sp, #8
    adr r0, f1              @ uaddr  (plain futex)
    adr r3, f2              @ uaddr2 (PI futex)
    mov r1, #12             @ FUTEX_CMP_REQUEUE_PI
    mov r2, #1              @ nr_wake
    ldr r5, [r0]            @ val3 = *uaddr  (expected value)
    str r5, [sp, #0]        @ 5th arg (val3) on stack
    mov r4, #0
    str r4, [sp, #4]        @ 6th arg (timeout) = NULL
    mov r7, #240            @ futex
    svc #0
    add sp, sp, #8
    pop {r4-r11, pc}
.balign 4
f1: .word 0
f2: .word 0
