.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    mov r0, #4              @ PR_SET_DUMPABLE
    mov r1, #1
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #172            @ prctl
    svc #0
    mov r0, #0
    ldr r0, [r0]            @ null deref -> SIGSEGV
1:  b 1b
