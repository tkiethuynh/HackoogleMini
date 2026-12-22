.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    mov r0, #0x1234
    pop {r4-r11, pc}
