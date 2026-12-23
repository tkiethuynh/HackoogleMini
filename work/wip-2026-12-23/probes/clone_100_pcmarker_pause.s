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
    mov r0, #0x5678
    pop {r4-r11,pc}
child:
    add r0, pc, #0x800
    sub r0, r0, #0x30
    mov r1, #0x1234
    str r1, [r0]
1:  mov r7, #29
    svc #0
    b 1b
