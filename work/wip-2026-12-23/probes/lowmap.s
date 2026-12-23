.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    @ mmap2(addr=0x0, len=0x1000, prot=3 RW, flags=0x32 MAP_FIXED|PRIVATE|ANON, fd=-1, off=0)
    mov r0, #0
    movw r1, #0x1000
    mov r2, #3
    mov r3, #0x32
    mvn r4, #0
    mov r5, #0
    str r4, [sp, #-8]!      @ fd = -1
    str r5, [sp, #4]        @ offset = 0
    mov r7, #192            @ mmap2
    svc #0
    add sp, sp, #8
    pop {r4-r11, pc}
