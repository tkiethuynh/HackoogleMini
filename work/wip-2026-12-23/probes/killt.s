.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    ldr r0, =65535          @ deliberately bogus pid
    mov r1, #0              @ signal 0 = probe only, no effect
    mov r7, #37             @ kill
    svc #0
    pop {r4-r11, pc}
