.arm
.syntax unified
.global _start
@ ops5: CRITICAL CONTROL. Single-threaded, NO clone. CMP_REQUEUE_PI with uaddr2 == 0
@ (no LOCK_PI first, so the PI futex word is unowned/zero) — exactly the argument set
@ that c20/c25 used. This separates "thread-based" from "argument-based".
@ res: +0x0c mmap  +0x10 cmp(nr_wake=1)  +0x14 cmp(nr_wake=0)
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
    @ uaddr1 = r11+0 (value 0), uaddr2 = r11+4 (value 0, UNOWNED)
    @ CMP_REQUEUE_PI(uaddr1, val=0, nr_wake=1, uaddr2, val3=0)
    add r0, r11, #0
    mov r1, #13
    mov r2, #0
    mov r3, #1
    add r4, r11, #4
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x10]
    @ same with nr_wake=0
    add r0, r11, #0
    mov r1, #13
    mov r2, #0
    mov r3, #0
    add r4, r11, #4
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x14]
    mov r0, r11
    pop {r4-r11, pc}
