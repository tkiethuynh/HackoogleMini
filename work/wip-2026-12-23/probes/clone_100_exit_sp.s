.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    sub sp, sp, #8
    mov r0, #0x100
    sub r1, sp, #0x1000
    bic r1, r1, #7
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq child
    add sp, sp, #8
    mov r0, #0x5678
    pop {r4-r11,pc}
child:
    mov r0, #0
    mov r7, #1
    svc #0
    b .
