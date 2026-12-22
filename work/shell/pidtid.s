.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    mov r7, #20
    svc #0
    mov r4, r0
    mov r7, #224
    svc #0
    orr r0, r0, r4, lsl #16
    pop {r4-r11, pc}
