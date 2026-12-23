.arm
.syntax unified
.global _start
@ b13: b11 shape but the SECOND child, instead of blocking in LOCK_PI, is blocked in a
@   PLAIN FUTEX_WAIT (op 0) on the SAME word the first child "owns" via LOCK_PI.
@   Plain wait doesn't read the PI owner at all. If this SURVIVES, the death needs the
@   *PI walk* (LOCK_PI contention), not just "two children, one blocked".
@ data: 08 lock 0c mmap 10 pidW 14 pidO 18 marker 1c Wlock 2c Owait 34 stacks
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
    mov r3, #0
    str r3, [r11, #0x68]
    movw r3, #0xB280
    movt r3, #0x0EE6
    str r3, [r11, #0x6c]
    add r0, r11, #0x68
    mov r1, #0
    mov r7, #162
    svc #0
    mov r3, #0x99
    str r3, [r11, #0x18]
    mov r0, r11
    pop {r4-r11, pc}
d1: add r0, r11, #0x08
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x1c]
w:  ldr r6, [r11, #0x120]
    add r6, r6, #1
    str r6, [r11, #0x120]
    b w
d2: @ plain FUTEX_WAIT on the SAME word (val=0: word currently 0). far-future ts at 0x60.
    mov r3, #0
    str r3, [r11, #0x60]
    movw r3, #0x86A0
    movt r3, #0x0001
    str r3, [r11, #0x64]
    add r0, r11, #0x08
    mov r1, #0
    mov r2, #0
    add r3, r11, #0x60
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x2c]
o:  ldr r6, [r11, #0x124]
    add r6, r6, #1
    str r6, [r11, #0x124]
    b o
