.arm
.syntax unified
.global _start
@ s1: WATCHDOG-STARVATION HYPOTHESIS TEST. One child; parent holds PI(chain); child blocks
@   in LOCK_PI(chain) -> by PI inheritance the PARENT (eval thread) gets boosted. Child also
@   spins? No: child blocks. Instead test the dual: CHILD owns chain, MAIN blocks in LOCK_PI
@   (child gets boosted, main blocks). Does a *boosting of a spinning child* matter?
@ Simpler decisive test: child sets SCHED_IDLE/FIFO? Can't. Instead:
@   child owns PI(chain) then spins at default prio; main does NOT block. (== b10, survives.)
@ This probe instead: child owns PI(chain), a 2nd child blocks on it (child boosted, 2nd child
@ blocked), and the OWNER child, while boosted, does nanosleep (NOT spin). If SURVIVES ->
@ the death was boosted-SPINNING (starvation), not the inversion itself.
@ data: 08 chain 0c mmap 10 pidW 14 pidO 18 marker 1c Wlock 2c Olock 60 ts 120 ctrW 124 ctrO 34 stacks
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
    @ W (owner) SLEEPS in 100ms chunks instead of spinning
w:  ldr r6, [r11, #0x120]
    add r6, r6, #1
    str r6, [r11, #0x120]
    mov r3, #0
    str r3, [r11, #0x70]
    movw r3, #0xA120
    movt r3, #0x05F5
    str r3, [r11, #0x74]
    add r0, r11, #0x70
    mov r1, #0
    mov r7, #162
    svc #0
    b w
d2: add r0, r11, #0x08
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x2c]
o:  ldr r6, [r11, #0x124]
    add r6, r6, #1
    str r6, [r11, #0x124]
    b o
