.arm
.syntax unified
.global _start
@ e1: THE QUESTION F141 RAISES. clone(CLONE_THREAD) child parks; parent then parks too.
@     NOTHING RETURNS. No futex. Tests whether the death is really tied to eval RETURN
@     rather than to "two tasks alive at all".
@ res: 0c mmap 10 clone_ret 18 parent_hb 1c child_mark 20 child_hb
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
    @ parent 500ms heartbeat
    mov r2, #0
    str r2, [r11, #0x110]
    movw r2, #0x12D0
    movt r2, #0x0007
    str r2, [r11, #0x114]
    @ child 500ms heartbeat
    mov r2, #0
    str r2, [r11, #0x120]
    movw r2, #0x12D0
    movt r2, #0x0007
    str r2, [r11, #0x124]
    @ clone child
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
    @ PARENT: heartbeat for 60 iterations (~30s) then park forever. NEVER RETURNS.
    mov r4, #0
phb:
    add r0, r11, #0x110
    mov r1, #0
    mov r7, #162
    svc #0
    add r4, r4, #1
    str r4, [r11, #0x18]
    cmp r4, #1000
    blt phb
phinx:  b phinx
child:
    movw r8, #0xBEEF
    movt r8, #0xDEAD
    str r8, [r11, #0x1c]
    mov r9, #0
2:  add r0, r11, #0x120
    mov r1, #0
    mov r7, #162
    svc #0
    add r9, r9, #1
    str r9, [r11, #0x20]
    b 2b
out:
    pop {r4-r11, pc}
