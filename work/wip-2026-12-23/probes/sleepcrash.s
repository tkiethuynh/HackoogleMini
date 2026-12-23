.arm
.syntax unified
.global _start
_start:
    @ prctl(PR_SET_DUMPABLE, 1)
    mov r0, #4
    mov r1, #1
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #172
    svc #0
    @ nanosleep(&ts, NULL) for 45s — long enough to observe survival
    adr r0, ts
    mov r1, #0
    mov r7, #162
    svc #0
    @ then null-deref
    mov r0, #0
    ldr r0, [r0]
1:  b 1b
.balign 4
ts:
    .word 45
    .word 0
