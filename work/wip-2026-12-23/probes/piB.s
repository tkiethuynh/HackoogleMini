.arm
.syntax unified
.global _start
@ Two-thread requeue-PI. Parent REQUERUER; child WAITER; nobody owns uaddr2.
@ So: child WAIT_REQUEUE_PI blocks; parent CMP_REQUEUE_PI should grant it (ret 1).
@ res: 0c mmap  10 clone  14 lockpi(should be skipped)  18 cmp  1c cmp_errno
@      20 child_wait  24 child_errno  28 child_done_flag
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
    @ parent: wait until child sets "in wait" flag (spin, bounded)
    mov r9, #0
2:  ldr r8, [r11, #0x28]
    cmp r8, #0
    bne 3f
    add r9, r9, #1
    movw r0, #0xff00
    movt r0, #0x0004
    cmp r9, r0
    blt 2b
3:  @ parent: FUTEX_CMP_REQUEUE_PI(uaddr1, val=1, uaddr2, val3=0)
    add r0, r11, #0
    mov r1, #13
    mov r2, #1
    add r3, r11, #4
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x18]
    str r7, [r11, #0x1c]
    mov r0, r11
    b out
child:
    @ signal "about to wait"
    mov r8, #1
    str r8, [r11, #0x28]
    @ FUTEX_WAIT_REQUEUE_PI(uaddr1, val=0, uaddr2, NULL)
    add r0, r11, #0
    mov r1, #10
    mov r2, #0
    add r3, r11, #4
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x20]
    str r7, [r11, #0x24]
    mov r8, #2
    str r8, [r11, #0x2c]
    @ bounded spin then return (parent returns its page base; child returns 0)
4:  b 4b
done:
    mov r0, r11
out:
    pop {r4-r11, pc}
