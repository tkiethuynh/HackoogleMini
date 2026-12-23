.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    sub sp, sp, #8
    sub r1, sp, #0x100
    movw r0, #0x0f00
    movt r0, #0x003d
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq child
    add sp, sp, #8
    pop {r4-r11,pc}
child:
    mov r7, #29
    svc #0
    b child
