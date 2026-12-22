.arm
.syntax unified
.global _start
@ c17: P holds LOCK_PI(uaddr2). Then clone a CLONE_THREAD child that IMMEDIATELY
@ calls FUTEX_WAIT_REQUEUE_PI(uaddr1->uaddr2). Parent then does CMP_REQUEUE_PI.
@ This is the handshake. Real timespecs. Results read from scratch page.
@ res: 0c mmap 10 clone 14 lockpi 18 cmp 1c unlock 20 child_magic 24 child_wait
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
    @ ---- uaddr1 (condvar) = 0, uaddr2 (PI) = 0 initially
    @ parent takes the PI lock FIRST
    add r0, r11, #4
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x14]
    @ child PI-wait timeout: 2s -> tv_sec=2, tv_nsec=0
    mov r2, #2
    str r2, [r11, #0x100]
    mov r2, #0
    str r2, [r11, #0x104]
    @ child park: 60s
    mov r2, #60
    str r2, [r11, #0x120]
    mov r2, #0
    str r2, [r11, #0x124]
    @ parent sleep 300ms -> tv_nsec=300000000 (0x11E1A300)
    mov r2, #0
    str r2, [r11, #0x110]
    movw r2, #0xA300
    movt r2, #0x11E1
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
    @ parent: let child enter WAIT_REQUEUE_PI
    add r0, r11, #0x110
    mov r1, #0
    mov r7, #162
    svc #0
    @ parent: FUTEX_CMP_REQUEUE_PI(uaddr1, val=0, nr_wake=1, uaddr2, val3=0)
    @ core ABI: r0=uaddr1 r1=op r2=val r3=timeout/nr_wake r4=uaddr2 r5=val3
    add r0, r11, #0
    mov r1, #13
    mov r2, #0
    mov r3, #1
    add r4, r11, #4
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x18]
    @ parent: UNLOCK_PI
    add r0, r11, #4
    mov r1, #7
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x1c]
    mov r0, r11
    b out
child:
    movw r8, #0xBEEF
    movt r8, #0xDEAD
    str r8, [r11, #0x20]
    @ FUTEX_WAIT_REQUEUE_PI(uaddr1, val=0, timeout=&ts(2s), uaddr2)
    add r0, r11, #0
    mov r1, #10
    mov r2, #0
    add r3, r11, #0x100
    add r4, r11, #4
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x24]
2:  add r0, r11, #0x120
    mov r1, #0
    mov r7, #162
    svc #0
    b 2b
out:
    pop {r4-r11, pc}
