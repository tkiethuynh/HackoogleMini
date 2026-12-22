.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    sub sp, sp, #16
    mvn r0, #0
    str r0, [sp, #0]
    str r0, [sp, #4]
    mov r0, #4
    mov r1, sp
    mov r7, #75
    svc #0
    add sp, sp, #16
    pop {r4-r11, pc}
