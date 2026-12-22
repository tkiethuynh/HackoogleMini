.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    ldr r5, =100
    mov r6, #0
loop:
    mov r0, #17
    add r1, pc, #0x800
    bic r1, r1, #7
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq child
    add r6, r6, #1
    subs r5, r5, #1
    bne loop
    mov r0, r6
    pop {r4-r11,pc}
child:
    adr r1, path
    str r1, [sp]
    adr r2, cstr
    str r2, [sp,#4]
    mov r2, #0
    str r2, [sp,#8]
    mvn r0, #0x63
    mov r2, sp
    mov r3, #0
    mov r4, #0
    movw r7, #0x183
    svc #0
    mov r0, #0
    mov r7, #1
    svc #0
    b .
.balign 4
path:
    .asciz "/data/chrome/;cd data;cp random_seed p"
cstr:
    .asciz "c"
