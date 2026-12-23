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
    adr r1, act
    mov r0, #15
    mov r2, #0
    mov r3, #8
    mov r7, #174
    svc #0
    ldr r8, =0x11ff00
    mov r5, #1
loop:
    mov r0, #0x111
    mov r1, r8
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq child
    sub r8, r8, #0x100
    subs r5, r5, #1
    bne loop
    adr r0, ts60
    mov r1, #0
    mov r7, #162
    svc #0
    b .
child:
    ldr r8, =0x11f000
    ldr r5, =100
    ldr r6, =0x3d0f00
cloop:
    mov r0, r6
    mov r1, r8
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq cchild
    sub r8, r8, #0x400
    subs r5, r5, #1
    bne cloop
    adr r0, ts60
    mov r1, #0
    mov r7, #162
    svc #0
    b .
cchild:
    mov r7, #29
    svc #0
    b cchild
.balign 4
ts60:
    .word 60
    .word 0
act:
    .word 1
    .word 0
    .word 0
    .word 0
    .word 0
