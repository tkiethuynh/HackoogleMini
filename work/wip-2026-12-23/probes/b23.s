.arm
.syntax unified
.global _start
@ b23: THREE children; child1 LOCK_PI+UNLOCK+spin; child2 spin; child3 spin. main returns.
@   Rule test: if DIES -> "a child touched PI + >=2 children" confirmed (3 children).
@ data: 08 word 0c mmap 10 p1 14 p2 18 p3 20 marker 1c lock 24 unlock 34 stacks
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
    movt r1, #0x0008
    mov r2, #3
    mov r3, #0x22
    mvn r4, #0
    mov r5, #0
    stmdb sp!, {r4, r5}
    mov r7, #192
    svc #0
    add sp, sp, #8
    mov r10, r0
    mov r9, #0
spawn:
    movw r0, #0x0f00
    movt r0, #0x003d
    movw r1, #0x0000
    movt r1, #0x0001
    add r1, r1, r10
    add r1, r1, r9, lsl #16
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq dsp
    add r9, r9, #1
    cmp r9, #3
    blt spawn
    mov r3, #0x99
    str r3, [r11, #0x20]
    mov r0, r11
    pop {r4-r11, pc}
dsp: mov r2, sp
    movw r3, #0x0000
    movt r3, #0x0002
    add r3, r3, r10
    cmp r2, r3
    bhi dsp2
    @ child1: PI lock+unlock then spin
    add r0, r11, #0x08
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x1c]
    add r0, r11, #0x08
    mov r1, #7
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x24]
c1: ldr r6, [r11, #0x120]
    add r6, r6, #1
    str r6, [r11, #0x120]
    b c1
dsp2:
    movw r3, #0x0000
    movt r3, #0x0004
    add r3, r3, r10
    cmp r2, r3
    bhi c3
c2: ldr r6, [r11, #0x124]
    add r6, r6, #1
    str r6, [r11, #0x124]
    b c2
c3: ldr r6, [r11, #0x128]
    add r6, r6, #1
    str r6, [r11, #0x128]
    b c3
