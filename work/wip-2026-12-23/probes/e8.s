.arm
.syntax unified
.global _start
@ e8: THE REAL TRIGGER SHAPE FOR THE GHOSTLOCK DEFECT (F96/F99/F103).
@   No parent LOCK_PI (F141: fatal). Child enters FUTEX_WAIT_REQUEUE_PI, parent requeues,
@   THEN parent KILLS/CANCELS the child's wait by signalling cancellation — the rollback path
@   remove_waiter() takes when a waiter is dequeued without acquiring the lock.
@   We approximate cancellation by having the parent do FUTEX_CMP_REQUEUE_PI with nr_wake=0
@   first (requeue without wake), then a second requeue that wakes it, then the child times out.
@   Every stage records its return code. Nothing returns; the probe just parks.
@ res: 0c mmap 10 clone 18 cmp0 1c child_wait 20 child_mark 24 cmp1 28 child_ul 2c hb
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
    @ child WAIT_REQUEUE_PI timeout 3s
    mov r2, #3
    str r2, [r11, #0x120]
    mov r2, #0
    str r2, [r11, #0x124]
    @ parent settle 250ms
    mov r2, #0
    str r2, [r11, #0x140]
    movw r2, #0xC350
    movt r2, #0x0003
    str r2, [r11, #0x144]
    @ heartbeat 500ms
    mov r2, #0
    str r2, [r11, #0x150]
    movw r2, #0x12D0
    movt r2, #0x0007
    str r2, [r11, #0x154]
    @ clone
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
    @ PARENT
    add r0, r11, #0x140
    mov r1, #0
    mov r7, #162
    svc #0
    @ REQUEUE 1: nr_wake=0  -> requeue the waiter WITHOUT waking it (defect path)
    add r0, r11, #0
    mov r1, #13
    mov r2, #0
    mov r3, #0
    add r4, r11, #4
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x18]
    @ settle 100ms
    mov r2, #0
    str r2, [r11, #0x160]
    movw r2, #0x86A0
    movt r2, #0x0005
    str r2, [r11, #0x164]
    add r0, r11, #0x160
    mov r1, #0
    mov r7, #162
    svc #0
    @ REQUEUE 2: nr_wake=1 -> now wake it
    add r0, r11, #0
    mov r1, #13
    mov r2, #0
    mov r3, #1
    add r4, r11, #4
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x24]
    @ park forever, heartbeating
    mov r4, #0
phb:
    add r0, r11, #0x150
    mov r1, #0
    mov r7, #162
    svc #0
    add r4, r4, #1
    str r4, [r11, #0x2c]
    b phb
child:
    movw r8, #0xBEEF
    movt r8, #0xDEAD
    str r8, [r11, #0x20]
    @ FUTEX_WAIT_REQUEUE_PI(uaddr1=0, op=9, val=0, ts=0x120, uaddr2=4, val3=0)
    add r0, r11, #0
    mov r1, #9
    mov r2, #0
    add r3, r11, #0x120
    add r4, r11, #4
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x1c]
    @ release the PI lock
    add r0, r11, #4
    mov r1, #7
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x28]
    mov r2, #0xAA
    str r2, [r11, #0x34]
park:  b park
out:
    pop {r4-r11, pc}
