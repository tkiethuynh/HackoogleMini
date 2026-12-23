.arm
.syntax unified
.global _start
@ b12: O blocks in LOCK_PI(chain) with a RELATIVE timeout (via futex val2=timeout ptr,
@   op FUTEX_LOCK_PI|FUTEX_CLOCK_REALTIME? no). 3.8 LOCK_PI supports timeout as arg2.
@   O: LOCK_PI(chain, timeout=100ms abs). If it times out, inversion resolves.
@   W owns chain, parks. Main returns. Tests whether a BOUNDED inversion avoids death.
@ data: 08 chain 0c mmap 10 pidW 14 pidO 18 marker 1c Wlock 2c Olock 60 ts 34 stacks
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
    str r11, [r11, #0x0c]
    @ ts = now+0.1s: use tv_sec=future, tv_nsec=100ms; but absolute monotonic. uptime small (~7000s).
    @ Use a large sec so it's future, then O's LOCK_PI effectively blocks ~forever => same as b11.
    @ Instead test CLOCK: set ts_sec=1 nsec=0 => absolute t=1s since boot => past => immediate timeout.
    mov r3, #0
    str r3, [r11, #0x60]
    mov r3, #0
    str r3, [r11, #0x64]
    mov r0, #0
    movw r1, #0x0000
    movt r1, #0x0006
    mov r2, #3
    mov r3, #0x22
    mvn r4, #0
    mov r5, #0
    stmdb sp!, {r4, r5}
    mov r7, #192
    svc #0
    add sp, sp, #8
    mov r10, r0
    movw r0, #0x0f00
    movt r0, #0x003d
    movw r1, #0x0000
    movt r1, #0x0001
    add r1, r1, r10
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq d1
    str r0, [r11, #0x10]
    movw r0, #0x0f00
    movt r0, #0x003d
    movw r1, #0x0000
    movt r1, #0x0003
    add r1, r1, r10
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq d2
    str r0, [r11, #0x14]
    mov r3, #0
    str r3, [r11, #0x68]
    movw r3, #0xB280
    movt r3, #0x0EE6
    str r3, [r11, #0x6c]
    add r0, r11, #0x68
    mov r1, #0
    mov r7, #162
    svc #0
    mov r3, #0x99
    str r3, [r11, #0x18]
    mov r0, r11
    pop {r4-r11, pc}
d1: add r0, r11, #0x08
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x1c]
w:  ldr r6, [r11, #0x120]
    add r6, r6, #1
    str r6, [r11, #0x120]
    b w
d2: add r0, r11, #0x08
    mov r1, #6
    mov r2, #0
    add r3, r11, #0x60
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x2c]
o:  ldr r6, [r11, #0x124]
    add r6, r6, #1
    str r6, [r11, #0x124]
    b o
