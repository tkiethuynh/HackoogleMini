.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    sub sp, sp, #8
    adr r0, path
    mov r1, #0
    mov r2, #0
    mov r7, #5
    svc #0
    add sp, sp, #8
    pop {r4-r11,pc}
path:
    .asciz "/proc/sys/kernel/core_pattern"
