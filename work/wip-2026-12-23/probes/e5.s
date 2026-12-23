.arm
.syntax unified
.global _start
@ e5: REQUEUE-PI HANDSHAKE THAT COMPLETES AND RETURNS.
@   No parent LOCK_PI. child WAIT_REQUEUE_PI w/ 1s timeout; parent requeues; child exits;
@   parent polls for child-exit flag then RETURNS so the result page can be read.
@ res: 0c mmap 10 clone_ret 18 cmp_ret 1c child_wait 20 child_mark 24 child_ul
@      28 child_done 2c poll 30 parent_done 34 phase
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
    @ child WAIT_REQUEUE_PI timeout 1s
    mov r2, #1
    str r2, [r11, #0x120]
    mov r2, #0
    str r2, [r11, #0x124]
    @ parent 250ms settle
    mov r2, #0
    str r2, [r11, #0x140]
    movw r2, #0xC350
    movt r2, #0x0003
    str r2, [r11, #0x144]
    @ poll 50ms
    mov r2, #0
    str r2, [r11, #0x150]
    movw r2, #0xC350
    movt r2, #0x0000
    str r2, [r11, #0x154]
    mov r2, #1
    str r2, [r11, #0x34]
    @ clone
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
    @ PARENT
    mov r2, #2
    str r2, [r11, #0x34]
    add r0, r11, #0x140
    mov r1, #0
    mov r7, #162
    svc #0
    mov r2, #3
    str r2, [r11, #0x34]
    @ CMP_REQUEUE_PI
    add r0, r11, #0
    mov r1, #13
    mov r2, #0
    mov r3, #1
    add r4, r11, #4
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x18]
    mov r2, #4
    str r2, [r11, #0x34]
    @ poll for child_done(0x28)==100, up to 60 x 50ms
    mov r4, #0
poll:
    ldr r5, [r11, #0x28]
    cmp r5, #100
    beq pollend
    add r0, r11, #0x150
    mov r1, #0
    mov r7, #162
    svc #0
    add r4, r4, #1
    cmp r4, #60
    blt poll
pollend:
    str r4, [r11, #0x2c]
    mov r2, #1
    str r2, [r11, #0x30]
    mov r0, r11
    b out
child:
    mov r2, #5
    str r2, [r11, #0x34]
    movw r8, #0xBEEF
    movt r8, #0xDEAD
    str r8, [r11, #0x20]
    @ FUTEX_WAIT_REQUEUE_PI(uaddr1=0, op=9, val=0, ts=0x120, uaddr2=4, val3=0)
    add r0, r11, #0
    mov r1, #9
    mov r2, #0
    add r3, r11, #0x120
    add r4, r11, #4
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x1c]
    @ release the PI lock if we own it
    add r0, r11, #4
    mov r1, #7
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x24]
    mov r8, #100
    str r8, [r11, #0x28]
    mov r8, #6
    str r8, [r11, #0x34]
    mov r0, #0
    mov r7, #1
    svc #0
out:
    pop {r4-r11, pc}
