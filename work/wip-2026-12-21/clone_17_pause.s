.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    sub sp, sp, #8
    mov r0, #17
    add r1, pc, #0x800
    bic r1, r1, #7
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq child
    add sp, sp, #8
    mov r0, #0x1234
    pop {r4-r11,pc}
child:
1:
    mov r7, #29
    svc #0
    b 1b
