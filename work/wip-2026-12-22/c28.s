.arm
.syntax unified
.global _start
@ c28: DECISIVE. Child parks in FUTEX_WAIT(uaddr1) — a REAL waiter in the bucket.
@      Parent does NOTHING except sleep 5s and return. NO requeue anywhere.
@ Survives -> fatality is the requeue acting on a waiter.
@ Dies     -> any parked child kills the renderer; kernel route closed.
@ res: 0c mmap 10 clone 14 child_wait_ret 18 child_flag 1c parent_slept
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
    @ child park fallback 120s at +0x120
    mov r2, #120
    str r2, [r11, #0x120]
    mov r2, #0
    str r2, [r11, #0x124]
    @ parent sleeps 5s at +0x110
    mov r2, #5
    str r2, [r11, #0x110]
    mov r2, #0
    str r2, [r11, #0x114]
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
    @ PARENT: sleep 5s. NO futex call of any kind.
    add r0, r11, #0x110
    mov r1, #0
    mov r7, #162
    svc #0
    str r0, [r11, #0x1c]
    mov r0, r11
    b out
child:
    mov r8, #0xA2
    str r8, [r11, #0x18]
    @ FUTEX_WAIT(uaddr1, val=0, timeout=&ts(120s))
    add r0, r11, #0
    mov r1, #0
    mov r2, #0
    add r3, r11, #0x120
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x14]
2:  add r0, r11, #0x120
    mov r1, #0
    mov r7, #162
    svc #0
    b 2b
out:
    pop {r4-r11, pc}
