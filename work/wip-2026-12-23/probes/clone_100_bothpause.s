.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    mov r0, #0x100
    add r1, pc, #0x800
    bic r1, r1, #7
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq child
parent:
    mov r7, #29
    svc #0
    b parent
child:
    mov r7, #29
    svc #0
    b child
