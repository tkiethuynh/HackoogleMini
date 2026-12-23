.arm
.syntax unified
.global _start
@ h4: PARENT never touches futex. CHILD does LOCK_PI(chain)+UNLOCK_PI then parks.
@     Fixed harness re-test of h3 (F117 child-only PI use fatal claim).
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
ch: add r0, r11, #0x08
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x1c]
    add r0, r11, #0x08
    mov r1, #7
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x20]
chp: mov r5, #0
chl: add r5, r5, #1
    str r5, [r11, #0x24]
    b chl
