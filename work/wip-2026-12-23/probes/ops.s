.arm
.syntax unified
.global _start
@ Single-threaded futex op probe. Returns page base; results at page+0x0c..
@ For each op: ret and errno captured. r7 (=240) preserved in a register not clobbered.
@ page layout: +0x00 uaddr1, +0x04 uaddr2 (PI), +0x08 ts, +0x0c.. results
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
    @ --- 1. LOCK_PI on uaddr2 ---
    add r0, r11, #4
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x10]
    @ --- 2. UNLOCK_PI on uaddr2 (we own it now) ---
    add r0, r11, #4
    mov r1, #7
    mov r7, #240
    svc #0
    str r0, [r11, #0x14]
    @ --- 3. CMP_REQUEUE_PI(uaddr1, val=1, uaddr2, val3=0) with NO waiter ---
    add r0, r11, #0
    mov r1, #13
    mov r2, #1
    add r3, r11, #4
    mov r4, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x18]
    @ --- 4. WAIT_REQUEUE_PI(uaddr1, val=0, uaddr2, ts=0) single thread ---
    @     expect EINVAL/EDEADLK rather than a trap
    add r0, r11, #0
    mov r1, #10
    mov r2, #0
    add r3, r11, #4
    mov r4, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x1c]
    mov r0, r11
    pop {r4-r11, pc}
