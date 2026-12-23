.arm
.syntax unified
.global _start
@ o2: SINGLE open("/proc/fts", O_RDONLY) then return readout at +0x18. Isolates which open kills.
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
    cmp r2, #0x100
    bne 1b
    movw r3, #0x2f70
    movt r3, #0x6f72
    str r3, [r11, #0x40]
    movw r3, #0x2f63
    movt r3, #0x7466
    str r3, [r11, #0x44]
    movw r3, #0x0073
    str r3, [r11, #0x48]
    add r0, r11, #0x40
    mov r1, #0
    mov r2, #0
    mov r7, #5
    svc #0
    str r0, [r11, #0x18]
    mov r0, r11
    pop {r4-r11, pc}
