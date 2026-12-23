.arm
.syntax unified
.global _start
@ Persistent evidence channel test: write(1, MARK, 8) then return immediately.
@ No clone, no sleep. Returns 1 on success, 0 on failure.
_start:
    push {r4-r11, lr}
    mov r0, #0
    movw r1, #0x1000
    mov r2, #3
    mov r3, #0x22
    mvn r4, #0
    mov r5, #0
    stmdb sp!, {r4, r5}
    mov r7, #192
    svc #0
    add sp, sp, #8
    mov r11, r0
    @ fill first 8 bytes with marker 0x4B52414D ('MARK') and 0x584F4257
    movw r2, #0x524d
    movt r2, #0x4b41
    str r2, [r11, #0]
    movw r2, #0x4257
    movt r2, #0x4f58
    str r2, [r11, #4]
    @ write(1, r11, 8)
    mov r0, #1
    mov r1, r11
    mov r2, #8
    mov r7, #4
    svc #0
    @ return: r0 = bytes written (8) or negative
    pop {r4-r11, pc}
