.arm
.syntax unified
.global _start
@ g6: ISOLATE CMP_REQUEUE_PI RETURN. One child parks (no PI at all, no WAIT_REQUEUE_PI).
@   Main calls FUTEX_CMP_REQUEUE_PI(wait, nr_wake=1, nr_requeue=1, uaddr2=target, val3=0)
@   with NO waiter on `wait` and target unlocked. This must return 0 (nothing to requeue),
@   proving the op is callable and giving us a clean baseline return in +0x18.
@   Then main stores markers and RETURNS.
@ data: 00 wait 04 target 08 chain 0c mmap 10 clone_ret 18 requeue_ret 1c marker 34 stacks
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
    mov r3, #0
1:  str r3, [r11, r2]
    add r2, r2, #4
    cmp r2, #0x400
    bne 1b
    str r11, [r11, #0x0c]
    mov r0, #0
    movw r1, #0x0000
    movt r1, #0x0004
    mov r2, #3
    mov r3, #0x22
    mvn r4, #0
    mov r5, #0
    stmdb sp!, {r4, r5}
    mov r7, #192
    svc #0
    add sp, sp, #8
    mov r10, r0
    movw r0, #0x0f00
    movt r0, #0x003d
    movw r1, #0x0000
    movt r1, #0x0001
    add r1, r1, r10
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq ch
    str r0, [r11, #0x10]
    @ CMP_REQUEUE_PI(wait, 1, 1, target, 0)
    add r0, r11, #0x00
    mov r1, #12
    mov r2, #1
    mov r3, #1
    add r4, r11, #0x04
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x18]
    mov r3, #0x99
    str r3, [r11, #0x1c]
    mov r0, r11
    pop {r4-r11, pc}
ch: mov r6, #0
1:  add r6, r6, #1
    str r6, [r11, #0x120]
    b 1b
