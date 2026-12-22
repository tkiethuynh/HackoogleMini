.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    @ socket(AF_UNIX=1, SOCK_STREAM=1, 0)
    mov r0, #1
    mov r1, #1
    mov r2, #0
    mov r7, #281
    svc #0
    mov r4, r0
    @ connect(fd, sockaddr, 31)
    mov r0, r4
    ldr r1, =sockaddr
    mov r2, #31
    mov r7, #283
    svc #0
    mov r5, r0
    @ write(fd, prop_msg, 128)
    mov r0, r4
    ldr r1, =prop_msg
    mov r2, #128
    mov r7, #4
    svc #0
    @ close(fd)
    mov r0, r4
    mov r7, #6
    svc #0
    @ return connect result
    mov r0, r5
    pop {r4-r11, pc}
.balign 4
sockaddr:
    .short 1
    .asciz "/dev/socket/property_service"
    .space 108 - 29
prop_msg:
    .word 1
    .asciz "ctl.restart"
    .space 32 - 12
    .asciz "watchdog"
    .space 92 - 9
