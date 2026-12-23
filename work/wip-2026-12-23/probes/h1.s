.arm
.syntax unified
.global _start
@ h1: the REAL requeue-PI handshake, correct ABI throughout.
@   parent: LOCK_PI(uaddr2) -> owns it
@   child (CLONE_THREAD): WAIT_REQUEUE_PI(uaddr1, val=0, timeout=200ms, uaddr2)
@   parent: CMP_REQUEUE_PI(uaddr1, val=0, nr_wake=1, uaddr2, val3=0)
@ res: +0x0c mmap +0x10 clone_ret +0x14 lockpi +0x18 cmp_ret
@      +0x20 child_magic +0x24 child_wait_ret +0x28 child_parked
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
    @ child PI-wait timeout 200ms at +0x100
    mov r2, #0
    movw r3, #0x0d40
    movt r3, #0x0003
    str r2, [r11, #0x100]
    str r3, [r11, #0x104]
    @ child park 120s at +0x120
    mov r2, #0
    movw r3, #0x1d80
    movt r3, #0x0007
    str r2, [r11, #0x120]
    str r3, [r11, #0x124]
    @ parent: LOCK_PI(uaddr2=r11+4) BEFORE forking so the child sees an owned target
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
    @ parent: let the child enter its wait (150ms)
    mov r2, #0
    movw r3, #0x93e0
    movt r3, #0x0004
    str r2, [r11, #0x110]
    str r3, [r11, #0x114]
    add r0, r11, #0x110
    mov r1, #0
    mov r7, #162
    svc #0
    @ parent: CMP_REQUEUE_PI(uaddr1, op13, val=0, r3=nr_wake=1, r4=uaddr2, r5=val3=0)
    add r0, r11, #0
    mov r1, #13
    mov r2, #0
    mov r3, #1
    add r4, r11, #4
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x18]
    @ parent: unlock the PI futex so it does not hold it forever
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
    mov r8, #0xd0
    str r8, [r11, #0x28]
2:  add r0, r11, #0x120
    mov r1, #0
    mov r7, #162
    svc #0
    b 2b
out:
    pop {r4-r11, pc}
