.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    @ mmap2(NULL, 4096, RW, MAP_PRIVATE|ANON)  flags=0x22 (no MAP_FIXED)
    mov r0, #0
    movw r1, #0x1000
    mov r2, #3
    mov r3, #0x22
    mvn r4, #0
    mov r5, #0
    str r4, [sp, #-8]!
    str r5, [sp, #4]
    mov r7, #192
    svc #0
    add sp, sp, #8
    pop {r4-r11, pc}
