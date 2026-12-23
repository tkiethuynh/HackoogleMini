.arm
.syntax unified
.global _start
@ d10: NO CLONE, NO FUTEX. Parent does 2 x 600ms sleeps then returns the scratch page.
@   Control for "does an early return alone kill the renderer?"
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
    mov r2, #0
    str r2, [r11, #0x110]
    movw r2, #0xDFE5
    movt r2, #0x23C3
    str r2, [r11, #0x114]
    mov r4, #0
phb:
    add r0, r11, #0x110
    mov r1, #0
    mov r7, #162
    svc #0
    add r4, r4, #1
    str r4, [r11, #0x1c]
    cmp r4, #2
    blt phb
    mov r0, r11
out:
    pop {r4-r11, pc}
