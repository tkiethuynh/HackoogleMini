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
    ldr r2, =200000
wait:
    subs r2, r2, #1
    bne wait
    add r0, pc, #0x7d0
    ldr r0, [r0]
    pop {r4-r11,pc}
child:
    add r0, pc, #0x800
    sub r0, r0, #0x3c
    mov r1, #0x1234
    str r1, [r0]
1:  b 1b
