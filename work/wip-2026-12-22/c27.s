.arm
.syntax unified
.global _start
@ c27: the probe every earlier one should have been — a REAL waiter in the bucket.
@   child: FUTEX_WAIT(uaddr1, 0) -> parks in the hash bucket (non-PI wait, op 0)
@   parent: 300ms later, FUTEX_CMP_REQUEUE(uaddr1, val=0, nr_wake=1, uaddr2=+4)
@ If this SURVIVES, requeue with a real waiter is fine and earlier deaths were empty-bucket artefacts.
@ res: 0c mmap 10 clone 14 parent_req 18 child_wait_ret 1c child_flag 20 lockpi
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
    @ child park fallback: 120s at +0x120
    mov r2, #120
    str r2, [r11, #0x120]
    mov r2, #0
    str r2, [r11, #0x124]
    @ parent sleep 300ms at +0x110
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
    @ parent: let the child park in FUTEX_WAIT
    add r0, r11, #0x110
    mov r1, #0
    mov r7, #162
    svc #0
    @ parent: FUTEX_CMP_REQUEUE(uaddr1, val=0, nr_wake=1, uaddr2=+4) — non-PI, real waiter present
    add r0, r11, #0
    mov r1, #4
    mov r2, #0
    mov r3, #1
    add r4, r11, #4
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x14]
    @ LOCK_PI on +4 to provoke the PI path next time
    add r0, r11, #4
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x20]
    mov r0, r11
    b out
child:
    mov r8, #0xA1
    str r8, [r11, #0x1c]
    @ FUTEX_WAIT(uaddr1, val=0, NULL)  op 0 -> real waiter in the bucket
    add r0, r11, #0
    mov r1, #0
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x18]
2:  add r0, r11, #0x120
    mov r1, #0
    mov r7, #162
    svc #0
    b 2b
out:
    pop {r4-r11, pc}
