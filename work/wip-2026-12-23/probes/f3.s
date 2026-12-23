.arm
.syntax unified
.global _start
@ f3: SINGLE THREAD. LOCK_PI(uncontended, succeeds), then park forever. NO clone.
@   Isolates "main holds a PI lock and parks" from any clone effect.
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
    add r0, r11, #0x08
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x1c]
    mov r4, #0
pl: add r4, r4, #1
    str r4, [r11, #0x18]
    b pl
