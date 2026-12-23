.arm
.syntax unified
.global _start
@ s3: perf_event_open(&attr, 0, -1, -1, 0) nr=364. Returning readout at +0x18.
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
    add r0, r11, #0x40
    mov r1, #0
    mvn r2, #0
    mvn r3, #0
    mov r4, #0
    mov r7, #364
    svc #0
    str r0, [r11, #0x18]
    mov r0, r11
out:
    pop {r4-r11, pc}
