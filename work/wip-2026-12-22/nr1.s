.arm
.syntax unified
.global _start
@ nr1: deliberately INVALID syscall number 999. Validates the hypothesis that an
@ unknown/out-of-range number is what produces SIGSYS (=> renderer death).
_start:
    push {r4-r11, lr}
    mov r0, #0
    mov r7, #999
    svc #0
    pop {r4-r11, pc}
