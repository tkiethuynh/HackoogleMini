.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    sub sp, sp, #8
    sub r1, sp, #0x100
    mov r0, #0x111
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
    sub r8, sp, #0x1000
    mov r5, #100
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
    mov r7, #29
    svc #0
    b .
cchild:
    mov r7, #29
    svc #0
    b cchild
