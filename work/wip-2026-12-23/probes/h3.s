.arm
.syntax unified
.global _start
@ h3: does the incompatibility come from PI use by `current`, or by PI use anywhere?
@ Parent ONLY clones (never touches the PI futex). Child (CLONE_THREAD) does
@ FUTEX_LOCK_PI then FUTEX_UNLOCK_PI, then parks. If the *child* can touch PI
@ without killing the process, the constraint is narrower than F116 stated.
@ res: +0x0c mmap +0x10 parent_clone_ret +0x14 child_lockpi +0x18 child_unlockpi
@      +0x1c child_parked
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
    @ parent sleep 400ms at +0x110
    mov r2, #0
    movw r3, #0x93e0
    movt r3, #0x0006
    str r2, [r11, #0x110]
    str r3, [r11, #0x114]
    @ child park 120s at +0x120
    mov r2, #0
    movw r3, #0x1d80
    movt r3, #0x0007
    str r2, [r11, #0x120]
    str r3, [r11, #0x124]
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
    @ parent: never touches the PI futex. just sleep, then return.
    add r0, r11, #0x110
    mov r1, #0
    mov r7, #162
    svc #0
    mov r0, r11
    b out
child:
    @ child: LOCK_PI then UNLOCK_PI on uaddr2
    add r0, r11, #4
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x14]
    add r0, r11, #4
    mov r1, #7
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x18]
    mov r8, #0xd1
    str r8, [r11, #0x1c]
2:  add r0, r11, #0x120
    mov r1, #0
    mov r7, #162
    svc #0
    b 2b
out:
    pop {r4-r11, pc}
