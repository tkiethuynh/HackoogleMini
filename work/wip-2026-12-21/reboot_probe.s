.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    sub sp, sp, #8
    ldr r0, =0xfee1dead
    ldr r1, =672274793
    ldr r2, =0x1234567
    mov r3, #0
    mov r7, #88
    svc #0
    add sp, sp, #8
    pop {r4-r11,pc}
