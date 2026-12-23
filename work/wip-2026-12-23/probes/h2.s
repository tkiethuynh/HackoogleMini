.arm
.syntax unified
.global _start
@ h2: discriminator. CLONE_THREAD child blocks in WAIT_REQUEUE_PI with a LONG VALID
@ timeout (120s). Parent does NOT requeue. Parent sleeps 500ms then returns.
@ If this SURVIVES -> "child blocked in PI wait" is fine; the killer is the parent's
@ CMP_REQUEUE_PI while a waiter is queued.
@ res: +0x0c mmap +0x10 clone_ret +0x14 lockpi +0x20 child_magic +0x24 child_wait_ret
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
    @ child PI wait timeout = 120s at +0x100  (LONG, valid)
    mov r2, #0
    movw r3, #0x1d80
    movt r3, #0x0007
    str r2, [r11, #0x100]
    str r3, [r11, #0x104]
    @ parent sleep 500ms at +0x110
    mov r2, #0
    movw r3, #0x93e0
    movt r3, #0x0007
    str r2, [r11, #0x110]
    str r3, [r11, #0x114]
    @ parent LOCK_PI(uaddr2) so the wait has a real owner
    add r0, r11, #4
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x14]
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
    @ parent: sleep 500ms, return. NO requeue.
    add r0, r11, #0x110
    mov r1, #0
    mov r7, #162
    svc #0
    mov r0, r11
    b out
child:
    movw r8, #0xbeef
    movt r8, #0xdead
    str r8, [r11, #0x20]
    add r0, r11, #0
    mov r1, #10
    mov r2, #0
    add r3, r11, #0x100
    add r4, r11, #4
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x24]
    @ if it returns, park in a long valid nanosleep
2:  add r0, r11, #0x100
    mov r1, #0
    mov r7, #162
    svc #0
    b 2b
out:
    pop {r4-r11, pc}
