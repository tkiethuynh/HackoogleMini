.arm
.syntax unified
.global _start
@ b20: SINGLE THREAD (no clone). LOCK_PI(word) then UNLOCK_PI(word), then spin. Main never returns.
@   Does PI use in a SINGLE thread kill? (ops single-thread rows were fine historically.)
@ data: 08 word 18 ctr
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
    add r0, r11, #0x08
    mov r1, #7
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
w:  ldr r6, [r11, #0x18]
    add r6, r6, #1
    str r6, [r11, #0x18]
    b w
