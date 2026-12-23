.arm
.syntax unified
.global _start
@ Single-threaded futex PI op probe. No clone, no exit. Returns scratch page in r0.
@ res: 0x0c mmap  0x10 LOCK_PI  0x14 LOCK_PI_errno  0x18 UNLOCK_PI
@      0x1c UNLOCK_errno 0x20 WAIT_REQ_PI 0x24 WAIT_REQ_errno
_start:
    push {r4-r11, lr}
    mov r0, #0
    movw r1, #0x4000
    mov r2, #3
    mov r3, #0x22
    mvn r4, #0
    mov r5, #0
    stmdb sp!, {r4, r5}
    mov r7, #240            @ futex syscall
    @ NOTE: use mmap first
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
    @ FUTEX_LOCK_PI(uaddr2)
    add r0, r11, #4
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x10]
    str r7, [r11, #0x14]
    @ FUTEX_UNLOCK_PI(uaddr2)
    add r0, r11, #4
    mov r1, #7
    svc #0
    str r0, [r11, #0x18]
    str r7, [r11, #0x1c]
    @ FUTEX_WAIT_REQUEUE_PI(uaddr1, val=0, uaddr2, timeout=10ms)
    add r0, r11, #0
    mov r1, #10
    mov r2, #0
    add r3, r11, #4
    add r4, r11, #0x100      @ timespec
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x20]
    str r7, [r11, #0x24]
    mov r0, r11
    pop {r4-r11, pc}
