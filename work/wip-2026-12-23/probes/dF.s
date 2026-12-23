.arm
.syntax unified
.global _start
@ dF: minimal shellcode — mmap scratch, write one marker, RETURN IMMEDIATELY. No clone, no futex, no sleep.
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
    mov r3, #16
1:  str r2, [r11, r2]
    add r2, r2, #4
    subs r3, r3, #1
    bne 1b
    str r11, [r11, #0x0c]
    mov r2, #0x77
    str r2, [r11, #0x18]
    mov r0, r11
out:
    pop {r4-r11, pc}
