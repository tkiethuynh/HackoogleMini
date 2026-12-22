.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    sub sp, sp, #8
    mov r7, #190
    svc #0
    cmp r0, #0
    beq child
    add sp, sp, #8
    pop {r4-r11,pc}
child:
    mov r0, #0
    mov r7, #1
    svc #0
    b child
