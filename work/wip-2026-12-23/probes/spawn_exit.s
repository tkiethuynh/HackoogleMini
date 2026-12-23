.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    ldr r5, =5
loop:
    ldr r0, =0x3d0f00
    add r1, pc, #0x600
    bic r1, r1, #7
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq child
    subs r5, r5, #1
    bne loop
    mov r0, #0x5678
    pop {r4-r11,pc}
child:
    mov r0, #0
    mov r7, #1
    svc #0
    b .
