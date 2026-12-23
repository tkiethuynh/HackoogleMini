.arm
.syntax unified
.global _start
@ c1x: clone(CLONE_THREAD), CHILD SYS_exit(0) immediately, parent parks. NO PI.
@   Contrast with f1 (child parks) and e1 (child parks). Tests whether death needs a LIVE child.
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
    str r11, [r11, #0x0c]
    movw r0, #0x0f00
    movt r0, #0x003d
    movw r1, #0x0000
    movt r1, #0x0002
    add r1, r1, r11
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq ch
    str r0, [r11, #0x10]
pp: mov r4, #0
pl: add r4, r4, #1
    str r4, [r11, #0x18]
    b pl
ch: mov r0, #0
    mov r7, #1
    svc #0
    b ch
