.arm
.syntax unified
.global _start
_start:
    mov r0, #4
    mov r1, #1
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #172
    svc #0
    ldr r8, =0x110000
    ldr r5, =30
    ldr r6, =0x3d0f00
loop:
    mov r0, r6
    mov r1, r8
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq child
    sub r8, r8, #16384
    subs r5, r5, #1
    bne loop
    mov r0, #0
    ldr r0, [r0]
child:
    mov r7, #29
    svc #0
    b child
