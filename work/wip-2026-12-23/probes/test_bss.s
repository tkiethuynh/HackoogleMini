.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    ldr r0, =0x11ff00
    mov r1, #0x1234
    str r1, [r0]
    ldr r0, [r0]
    pop {r4-r11,pc}
