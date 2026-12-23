.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    sub sp, sp, #8
    mvn r0, #0x63
    adr r1, path
    mov r2, #0
    mov r3, #0
    mov r7, #322
    svc #0
    add sp, sp, #8
    pop {r4-r11,pc}
path:
    .asciz "/proc/sys/kernel/core_pattern"
