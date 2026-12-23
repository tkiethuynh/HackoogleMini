.arm
.syntax unified
.global _start
@ BISECT 1: mmap + clone ONLY. No futex. Child parks in one long nanosleep.
@ Parent returns scratch base immediately. res: +0x0c mmap, +0x10 clone_ret, +0x14 child_wrote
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
    mov r3, #8
1:  str r2, [r11, r2]
    add r2, r2, #4
    subs r3, r3, #1
    bne 1b
    str r11, [r11, #0x0c]
    @ timespec 120s at +0x100
    mov r2, #0
    movw r3, #0x1d80
    movt r3, #0x0007
    str r2, [r11, #0x100]
    str r3, [r11, #0x104]
    @ non-PI futex: FUTEX_WAKE(uaddr2, 1)  -> harmless, returns 0
    add r0, r11, #4
    mov r1, #1
    mov r2, #1
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x18]
    @ getpid
    mov r7, #20
    svc #0
    str r0, [r11, #0x1c]
    @ child stack
    mov r0, #0
    movw r1, #0x0000
    movt r1, #0x0002
    mov r2, #3
    mov r3, #0x22
    mvn r4, #0
    mov r5, #0
    stmdb sp!, {r4, r5}
    mov r7, #192
    svc #0
    add sp, sp, #8
    mov r10, r0
    movw r6, #0x0000
    movt r6, #0x0002
    add r6, r10, r6
    movw r0, #0x0f00
    movt r0, #0x003d
    mov r1, r6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    str r0, [r11, #0x10]
    cmp r0, #0
    beq child
    mov r0, r11
    b out
child:
    mov r8, #1
    str r8, [r11, #0x14]
2:  add r0, r11, #0x100
    mov r1, #0
    mov r7, #162
    svc #0
    b 2b
out:
    pop {r4-r11, pc}
