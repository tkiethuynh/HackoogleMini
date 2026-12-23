.arm
.syntax unified
.global _start
@ t1: READOUT-CHANNEL TEST. clone a child that parks forever; main stores markers and RETURNS.
@   If out shows 18=153 (0x99) and 10=<clone_ret>, the eval-return readout works even with a
@   live parked child => we have a channel to read trigger return values.
@   If out empty + death ~2s => return-with-live-child kills before readback.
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
    mov r3, #1
    str r3, [r11, #0x14]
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
    mov r3, #0x99
    str r3, [r11, #0x18]
    mov r0, r11
out:
    pop {r4-r11, pc}
ch: movw r8, #0xBEEF
    movt r8, #0xDEAD
    str r8, [r11, #0x1c]
chl:mov r5, #0
1:  add r5, r5, #1
    str r5, [r11, #0x20]
    b 1b
