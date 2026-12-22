.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    mov r0, #0x111
    add r1, pc, #0x800
    bic r1, r1, #7
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq child
    pop {r4-r11,pc}
child:
    mov r0, #0
    mov r7, #1
    svc #0
    b .
