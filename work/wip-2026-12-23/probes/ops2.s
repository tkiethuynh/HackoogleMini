.arm
.syntax unified
.global _start
@ DECISIVE: is FUTEX_WAIT_REQUEUE_PI filtered to a trap once it reaches the real path?
@ Single-threaded, CORRECT ABI (r3=timeout, r4=uaddr2), 100ms timeout so it cannot block forever.
@ If permitted -> returns -110 (ETIMEDOUT). If trapped -> process dies with no output.
@ res: +0x0c mmap  +0x10 lockpi  +0x14 unlockpi  +0x18 waitreq  +0x1c cmp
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
    @ 100ms timespec at +0x100
    mov r2, #0
    movw r3, #0x86a0
    movt r3, #0x0001
    str r2, [r11, #0x100]
    str r3, [r11, #0x104]
    @ 1. LOCK_PI(uaddr2=r11+4)  -> take ownership so WAIT_REQUEUE_PI has a real owner
    add r0, r11, #4
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x10]
    @ 2. WAIT_REQUEUE_PI(uaddr1=r11+0, val=0, timeout=&ts, uaddr2=r11+4)
    @    correct ABI: r3=timeout, r4=uaddr2
    add r0, r11, #0
    mov r1, #10
    mov r2, #0
    add r3, r11, #0x100
    add r4, r11, #4
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x18]
    @ 3. UNLOCK_PI(uaddr2)
    add r0, r11, #4
    mov r1, #7
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x14]
    mov r0, r11
    pop {r4-r11, pc}
