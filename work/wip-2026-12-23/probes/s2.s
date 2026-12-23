.arm
.syntax unified
.global _start
@ s2: select(0, NULL, NULL, NULL, &tv) nr=142. Returning readout at +0x18.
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
    @ timespec at +0x40 = {0,0}
    mov r3, #0
    str r3, [r11, #0x40]
    str r3, [r11, #0x44]
    mov r0, #0
    mov r1, #0
    mov r2, #0
    mov r3, #0
    add r4, r11, #0x40
    mov r5, #0
    mov r7, #142
    svc #0
    str r0, [r11, #0x18]
    mov r0, r11
out:
    pop {r4-r11, pc}
