.arm
.syntax unified
.global _start
@ c32: DIAGNOSTIC for c30/c31. Same as c31 but the CHILD NEVER TOUCHES FUTEX AT ALL:
@   child just sets its marker and exit(0) after 300ms. Parent does the identical
@   LOCK_PI + CMP_REQUEUE_PI + poll sequence.
@   If this SURVIVES -> the fast death in c30/c31 is caused by the PI futex ops themselves.
@   If this DIES     -> the fast death is caused by the parent's PI lock + clone interaction.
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
    @ child sleep 300ms
    mov r2, #0
    str r2, [r11, #0x120]
    movw r2, #0x1A80
    movt r2, #0x003D
    str r2, [r11, #0x124]
    @ parent step 300ms
    mov r2, #0
    str r2, [r11, #0x110]
    movw r2, #0xA300
    movt r2, #0x11E1
    str r2, [r11, #0x114]
    @ poll 100ms
    mov r2, #0
    str r2, [r11, #0x140]
    movw r2, #0x86A0
    movt r2, #0x0005
    str r2, [r11, #0x144]
    @ LOCK_PI(uaddr2)
    add r0, r11, #4
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x14]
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
    @ PARENT: step sleep, then CMP_REQUEUE_PI, then poll for child done
    add r0, r11, #0x110
    mov r1, #0
    mov r7, #162
    svc #0
    add r0, r11, #0
    mov r1, #13
    mov r2, #0
    mov r3, #1
    add r4, r11, #4
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x18]
    mov r4, #0
poll:
    ldr r5, [r11, #0x28]
    cmp r5, #100
    beq pollend
    add r0, r11, #0x140
    mov r1, #0
    mov r7, #162
    svc #0
    add r4, r4, #1
    cmp r4, #40
    blt poll
pollend:
    str r4, [r11, #0x2c]
    mov r2, #1
    str r2, [r11, #0x30]
    mov r0, r11
    b out
child:
    movw r8, #0xBEEF
    movt r8, #0xDEAD
    str r8, [r11, #0x20]
    add r0, r11, #0x120
    mov r1, #0
    mov r7, #162
    svc #0
    mov r8, #100
    str r8, [r11, #0x28]
    mov r0, #0
    mov r7, #1
    svc #0
out:
    pop {r4-r11, pc}
