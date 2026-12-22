.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    ldr r0, =memfd_name
    mov r1, #0
    mov r7, #385
    svc #0
    pop {r4-r11, pc}
.balign 4
memfd_name:
    .asciz "memfd"
