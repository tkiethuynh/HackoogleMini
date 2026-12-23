.arm
.syntax unified
.global _start
@ BISECT 2: clone + child enters FUTEX_WAIT_REQUEUE_PI and BLOCKS. Parent does NOT requeue.
@ Parent sleeps 100ms so the child provably reaches the wait, then returns.
@ res: +0x0c mmap  +0x10 clone_ret  +0x14 child_magic(before wait)  +0x18 child_after_wait
@      +0x1c child_wait_ret  +0x20 child_errno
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
    @ timespec 120s for child park at +0x100 ; 100ms for parent at +0x110
    movw r3, #0x1d80
    movt r3, #0x0007
    str r2, [r11, #0x100]
    str r3, [r11, #0x104]
    movw r3, #0x86a0
    movt r3, #0x0001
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
    @ parent: sleep 100ms, then report
    add r0, r11, #0x110
    mov r1, #0
    mov r7, #162
    svc #0
    mov r0, r11
    b out
child:
    movw r8, #0xbeef
    movt r8, #0xdead
    str r8, [r11, #0x14]
    @ FUTEX_WAIT_REQUEUE_PI(uaddr1, val=0, uaddr2, NULL) -> should block
    add r0, r11, #0
    mov r1, #10
    mov r2, #0
    add r3, r11, #4
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x1c]
    str r7, [r11, #0x20]
    mov r8, #0xc
    str r8, [r11, #0x18]
2:  add r0, r11, #0x100
    mov r1, #0
    mov r7, #162
    svc #0
    b 2b
out:
    pop {r4-r11, pc}
