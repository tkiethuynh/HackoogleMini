.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    mov r0, #1
    mov r1, #1
    mov r2, #0
    mov r7, #281
    svc #0
    mov r4, r0
    mov r0, r4
    ldr r1, =sockaddr
    mov r2, #31
    mov r7, #283
    svc #0
    mov r5, r0
    mov r0, r4
    ldr r1, =prop_msg
    mov r2, #128
    mov r3, #0x4000
    mov r4, #0
    mov r5, #0
    mov r7, #290
    svc #0
    mov r6, r0
    mov r0, r4
    mov r7, #6
    svc #0
    mov r0, r6
    pop {r4-r11, pc}
.balign 4
sockaddr:
    .short 1
    .asciz "/dev/socket/property_service"
    .space 108 - 29
prop_msg:
    .word 1
    .asciz "persist.testprop"
    .space 32 - 18
    .asciz "hello"
    .space 92 - 6
