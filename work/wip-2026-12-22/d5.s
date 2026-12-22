.arm
.syntax unified
.global _start
@ d5: CRASH CONTROL. clone(CLONE_THREAD) + heartbeats, then an undefined instruction at ~1s.
@   Purpose: if :9222 also goes 000 here, then "cdp died" is NOT specific to the requeue —
@   it is what ANY renderer crash produces, and F124-F132's instrument was measuring the endpoint.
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
    mov r4, #0
phb:
    mov r2, #1
    str r2, [r11, #0x110]
    mov r2, #0
    str r2, [r11, #0x114]
    add r0, r11, #0x110
    mov r1, #0
    mov r7, #162
    svc #0
    add r4, r4, #1
    str r4, [r11, #0x18]
    cmp r4, #1
    blt phb
    @ ---- deliberate crash: UDF
    .inst 0xe7f000f0
child:
    movw r8, #0xBEEF
    movt r8, #0xDEAD
    str r8, [r11, #0x1c]
2:  add r0, r11, #0x120
    mov r1, #0
    mov r7, #162
    svc #0
    b 2b
out:
    pop {r4-r11, pc}
