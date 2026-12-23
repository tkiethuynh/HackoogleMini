.arm
.syntax unified
.global _start
@ b4: TWO children both blocked in plain FUTEX_WAIT (op 0) on two distinct zero words,
@   far-future abs timeout. Main stores 0x99 and RETURNS. No PI, no lock, no requeue.
@   If DIES: ">=2 siblings blocked in futex + eval return" is the fatal ingredient.
@   If SURVIVES: g8's death needs the PI lock/chain, not just 2 futex waiters.
@ data: 00 w1 04 w2 0c mmap 10 pid1 14 pid2 18 marker 60 ts 34 stacks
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
    cmp r2, #0x400
    bne 1b
    str r11, [r11, #0x0c]
    mov r3, #0
    str r3, [r11, #0x60]
    movw r3, #0x86A0
    movt r3, #0x0001
    str r3, [r11, #0x64]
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
    beq d1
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
d1: add r0, r11, #0x00
    b dowait
d2: add r0, r11, #0x04
dowait:
    mov r1, #0
    mov r2, #0
    add r3, r11, #0x60
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
w:  ldr r6, [r11, #0x120]
    add r6, r6, #1
    str r6, [r11, #0x120]
    b w
