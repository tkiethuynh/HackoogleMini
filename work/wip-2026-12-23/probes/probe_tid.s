.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    ldr r0, =0x3d0f00
    add r1, pc, #0x800
    bic r1, r1, #7
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq child
    adr r2, shared
    ldr r3, =20000000
wait:
    ldr r0, [r2]
    cmp r0, #0
    bne done
    subs r3, r3, #1
    bne wait
    mov r0, #0
done:
    pop {r4-r11,pc}
child:
    mov r7, #224
    svc #0
    adr r1, shared
    str r0, [r1]
    mov r7, #29
    svc #0
    b child
.balign 4
shared:
    .word 0
