.arm
.syntax unified
.global _start
@ ops4: DECISIVE control. Single-threaded, CORRECT ABI:
@   futex(uaddr1=0, CMP_REQUEUE_PI=13, val=0, nr_wake=1, uaddr2=&pi, val3=0)
@ NO clone anywhere. If this DIES -> the filter inspects futex args and traps op 13.
@ If it SURVIVES with errno -> op 13 is allowed, and the deaths need a second thread.
@ res: +0x0c mmap  +0x10 lockpi  +0x14 cmp  +0x18 unlock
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
    @ LOCK_PI(uaddr2) first, exactly as c19 did
    add r0, r11, #4
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x10]
    @ CMP_REQUEUE_PI with VALID ABI
    add r0, r11, #0
    mov r1, #13
    mov r2, #0
    mov r3, #1
    add r4, r11, #4
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x14]
    @ UNLOCK_PI
    add r0, r11, #4
    mov r1, #7
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x18]
    mov r0, r11
    pop {r4-r11, pc}
