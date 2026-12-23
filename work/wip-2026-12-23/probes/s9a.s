.arm
.syntax unified
.global _start
@ s9a: ONE open only: /proc/loadavg O_RDONLY -> 18. Minimal, to see if this specific
@   call is the fatal one (s8 died; s6 survived with different paths).
_start:
    push {r4-r11, lr}
    mov r0, #0
    movw r1, #0x4000
    mov r2, #3
    mov r3, #0x22
    mvn r4, #0
    mov r5, #0
    stmdb sp!, {r4, r5}
    mov r7, #192
    svc #0
    add sp, sp, #8
    mov r11, r0
    mov r3, #0
    str r3, [r11, #0x18]
    adr r0, p
    mov r1, #0
    mov r2, #0
    mov r7, #5
    svc #0
    str r0, [r11, #0x18]
    mov r0, r11
    pop {r4-r11, pc}
p: .asciz "/proc/loadavg"
