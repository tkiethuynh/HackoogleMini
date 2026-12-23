.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    @ ptrace(PTRACE_TRACEME=0, 0, 0, 0) — harmless self-request, reveals errno
    mov r0, #0
    mov r1, #0
    mov r2, #0
    mov r3, #0
    mov r7, #26
    svc #0
    pop {r4-r11, pc}
