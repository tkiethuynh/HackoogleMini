.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    mov r0, #39             @ PR_GET_NO_NEW_PRIVS
    mov r1, #0
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #172            @ prctl
    svc #0
    pop {r4-r11, pc}
