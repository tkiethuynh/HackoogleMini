.arm
.syntax unified
.global _start
@ Two-thread requeue-PI handshake. NO spinning anywhere (avoids renderer starvation kills).
@ Parent = requeuer. Child = waiter. Nobody owns uaddr2 -> requeue should grant it (ret 1).
@ res: 0c mmap 10 clone 14 cmp 18 cmp_errno 1c child_wait 20 child_errno 24 child_phase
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
    @ timespec at +0x100: 50 ms
    mov r2, #0
    movw r3, #0x9680
    movt r3, #0x02fa
    str r2, [r11, #0x100]
    str r3, [r11, #0x104]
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
    blt done
    @ parent: nanosleep 50ms, letting child enter the wait
    add r0, r11, #0x100
    mov r1, #0
    mov r7, #162
    svc #0
    @ parent: FUTEX_CMP_REQUEUE_PI(uaddr1, val=1, uaddr2, val3=0)
    add r0, r11, #0
    mov r1, #13
    mov r2, #1
    add r3, r11, #4
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x14]
    str r7, [r11, #0x18]
    mov r0, r11
    b out
child:
    mov r8, #1
    str r8, [r11, #0x24]
    @ FUTEX_WAIT_REQUEUE_PI(uaddr1, val=0, uaddr2, NULL) - blocks, no spinning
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
    mov r8, #2
    str r8, [r11, #0x24]
    @ park in a long nanosleep (no CPU burn)
    mov r2, #0
    mov r3, #600
    str r2, [r11, #0x108]
    str r3, [r11, #0x10c]
2:  add r0, r11, #0x108
    mov r1, #0
    mov r7, #162
    svc #0
    b 2b
done:
    mov r0, r11
out:
    pop {r4-r11, pc}
