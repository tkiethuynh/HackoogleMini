.arm
.syntax unified
.global _start
@ d8: invalid futex op 99 (ENOSYS) - minimal kernel work (after ~1.2s) so we capture the scratch page BEFORE the ~3.5s death.
@   child issues FUTEX_CMP_REQUEUE (op 4), records its return in 0x14, then heartbeats in 0x18.
@   parent heartbeat counter in 0x1c.
@ res: 0c mmap 10 clone_ret 14 REQUEUE_RET 18 CHILD_HB 1c PARENT_HB 20 CHILD_MARK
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
    mov r2, #1
    str r2, [r11, #0x110]
    mov r2, #0
    str r2, [r11, #0x114]
    mov r2, #60
    str r2, [r11, #0x120]
    mov r2, #0
    str r2, [r11, #0x124]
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
    @ PARENT: 2 heartbeats of 600ms, then RETURN the scratch page
    mov r4, #0
phb:
    mov r2, #0
    str r2, [r11, #0x110]
    movw r2, #0xDFE5
    movt r2, #0x23C3
    str r2, [r11, #0x114]
    add r0, r11, #0x110
    mov r1, #0
    mov r7, #162
    svc #0
    add r4, r4, #1
    str r4, [r11, #0x1c]
    cmp r4, #2
    blt phb
    mov r0, r11
    b out
child:
    movw r8, #0xBEEF
    movt r8, #0xDEAD
    str r8, [r11, #0x20]
    @ small delay so parent is well into its sleeps
    mov r2, #0
    str r2, [r11, #0x100]
    movw r2, #0x9480
    movt r2, #0x0073
    str r2, [r11, #0x104]
    add r0, r11, #0x100
    mov r1, #0
    mov r7, #162
    svc #0
    @ futex with INVALID op 99 -> ENOSYS, no bucket walk at all
    add r0, r11, #0
    mov r1, #99
    mov r2, #0
    mov r3, #1
    add r4, r11, #4
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x14]
    mov r8, #0
childhb:
    mov r2, #1
    str r2, [r11, #0x120]
    mov r2, #0
    str r2, [r11, #0x124]
    add r0, r11, #0x120
    mov r1, #0
    mov r7, #162
    svc #0
    add r8, r8, #1
    str r8, [r11, #0x18]
    cmp r8, #30
    blt childhb
    mov r0, r11
    b out
out:
    pop {r4-r11, pc}
