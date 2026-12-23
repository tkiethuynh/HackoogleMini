.arm
.syntax unified
.global _start
@ c14: DISCRIMINATOR. Child is created FIRST and parks (valid 60s nanosleep).
@ Then the PARENT takes LOCK_PI while the child already exists, then releases it.
@ If this dies -> PI acquisition with an existing thread is the fatal step.
@ If this survives -> the fatal step is clone *while PI state exists*.
@ res: +0x0c mmap +0x10 clone_ret +0x14 lockpi +0x18 unlockpi +0x1c child_magic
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
    mov r3, #16
1:  str r2, [r11, r2]
    add r2, r2, #4
    subs r3, r3, #1
    bne 1b
    str r11, [r11, #0x0c]
    @ child park 60s at +0x120
    mov r2, #0
    movw r3, #0xE100
    movt r3, #0x0003
    str r2, [r11, #0x120]
    str r3, [r11, #0x124]
    @ parent sleep 150ms at +0x110 (let child settle)
    mov r2, #0
    movw r3, #0x93e0
    movt r3, #0x0002
    str r2, [r11, #0x110]
    str r3, [r11, #0x114]
    @ child stack
    mov r0, #0
    movw r1, #0x0000
    movt r1, #0x0002
    mov r2, #3
    mov r3, #0x22
    mvn r4, #0
    mov r5, #0
    stmdb sp!, {r4, r5}
    mov r7, #192
    svc #0
    add sp, sp, #8
    mov r10, r0
    movw r6, #0x0000
    movt r6, #0x0002
    add r6, r10, r6
    movw r0, #0x0f00
    movt r0, #0x003d
    mov r1, r6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    str r0, [r11, #0x10]
    cmp r0, #0
    beq child
    @ ---- parent: child already exists. sleep briefly, THEN take LOCK_PI ----
    add r0, r11, #0x110
    mov r1, #0
    mov r7, #162
    svc #0
    add r0, r11, #4
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x14]
    @ release it
    add r0, r11, #4
    mov r1, #7
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x18]
    @ sleep a bit, then return
    add r0, r11, #0x110
    mov r1, #0
    mov r7, #162
    svc #0
    mov r0, r11
    b out
child:
    movw r8, #0xbeef
    movt r8, #0xdead
    str r8, [r11, #0x1c]
2:  add r0, r11, #0x120
    mov r1, #0
    mov r7, #162
    svc #0
    b 2b
out:
    pop {r4-r11, pc}
