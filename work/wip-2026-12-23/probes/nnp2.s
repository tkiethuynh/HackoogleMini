.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    @ prctl(PR_SET_NO_NEW_PRIVS=38, 1) — sets the flag; if already 1, harmless
    mov r0, #38
    mov r1, #1
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #172
    svc #0
    pop {r4-r11, pc}
