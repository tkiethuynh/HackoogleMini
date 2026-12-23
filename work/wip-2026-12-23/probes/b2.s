.arm
.syntax unified
.global _start
@ b2: child does FUTEX_WAIT_REQUEUE_PI (op 11) on word0==0, far-future abs ts, uaddr2=word4.
@   NO other thread touches anything; target unlocked. Main returns readout.
@   Isolates "WAIT_REQUEUE_PI syscall in a child + return" from any cycle/requeue.
@ data: 00 w 04 t 0c mmap 10 pid 18 marker 20 childret 60 ts 34 stacks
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
    cmp r2, #0x400
    bne 1b
    str r11, [r11, #0x0c]
    mov r3, #0
    str r3, [r11, #0x60]
    movw r3, #0x86A0
    movt r3, #0x0001
    str r3, [r11, #0x64]
    mov r0, #0
    movw r1, #0x0000
    movt r1, #0x0004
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
    beq ch
    str r0, [r11, #0x10]
    mov r3, #0x99
    str r3, [r11, #0x18]
    mov r0, r11
    pop {r4-r11, pc}
ch: add r0, r11, #0x00
    mov r1, #11
    mov r2, #0
    add r3, r11, #0x60
    add r4, r11, #0x04
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x20]
w:  ldr r6, [r11, #0x120]
    add r6, r6, #1
    str r6, [r11, #0x120]
    b w
