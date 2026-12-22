.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    mov r0, #-1
    ldr r1, =sockaddr
    mov r2, #31
    mov r7, #283
    svc #0
    pop {r4-r11, pc}
.balign 4
sockaddr:
    .short 1
    .asciz "/dev/socket/property_service"
    .space 108 - 29
