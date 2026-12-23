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

    ldr r8, =stack_top
    ldr r5, =1000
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
    ldr r1, =timespec
    mov r7, #162
    svc #0
    mov r0, #0
    ldr r0, [r0]
child:
    mov r7, #29
    svc #0
    b child
.balign 4
timespec:
    .word 1
    .word 0
.lcomm stack_area, 1000*16384
.equ stack_top, stack_area + 1000*16384
