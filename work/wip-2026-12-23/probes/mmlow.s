.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    @ mmap2(0x10000, 4096, RW, MAP_FIXED|PRIVATE|ANON, -1, 0)  flags=0x32
    movw r0, #0x0000
    movt r0, #0x0001
    movw r1, #0x1000
    mov r2, #3
    mov r3, #0x32
    mvn r4, #0
    mov r5, #0
    str r4, [sp, #-8]!
    str r5, [sp, #4]
    mov r7, #192
    svc #0
    add sp, sp, #8
    pop {r4-r11, pc}
