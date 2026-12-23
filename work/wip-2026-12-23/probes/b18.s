.arm
.syntax unified
.global _start
@ b18: TWO children, NEITHER touches any futex/PI. Both spin. Main returns 0x99.
@   Pure control: does "2 spinning children + return" die? (Should mirror r6 which was 3 children
@   and survived, but r6 children wrote the SAME counter; here separate counters.)
@ data: 0c mmap 10 pid1 14 pid2 18 marker 120 c1 124 c2 34 stacks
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
    mov r2, #0
    mov r3, #0
1:  str r3, [r11, r2]
    add r2, r2, #4
    cmp r2, #0x100
    bne 1b
    str r11, [r11, #0x0c]
    mov r0, #0
    movw r1, #0x0000
    movt r1, #0x0006
    mov r2, #3
    mov r3, #0x22
    mvn r4, #0
    mov r5, #0
    stmdb sp!, {r4, r5}
    mov r7, #192
    svc #0
    add sp, sp, #8
    mov r10, r0
    movw r0, #0x0f00
    movt r0, #0x003d
    movw r1, #0x0000
    movt r1, #0x0001
    add r1, r1, r10
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq d2
    str r0, [r11, #0x10]
    movw r0, #0x0f00
    movt r0, #0x003d
    movw r1, #0x0000
    movt r1, #0x0003
    add r1, r1, r10
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq d2
    str r0, [r11, #0x14]
    mov r3, #0x99
    str r3, [r11, #0x18]
    mov r0, r11
    pop {r4-r11, pc}
d2: mov r2, sp
    movw r3, #0x0000
    movt r3, #0x0002
    add r3, r3, r10
    cmp r2, r3
    blo c1
    b c2
c1: ldr r6, [r11, #0x120]
    add r6, r6, #1
    str r6, [r11, #0x120]
    b c1
c2: ldr r6, [r11, #0x124]
    add r6, r6, #1
    str r6, [r11, #0x124]
    b c2
