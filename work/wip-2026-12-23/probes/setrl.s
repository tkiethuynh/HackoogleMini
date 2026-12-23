.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    mov r0, #4              @ RLIMIT_CORE
    adr r1, rl
    mov r7, #164            @ setrlimit
    svc #0
    pop {r4-r11, pc}
.balign 4
rl:
    .word 0xffffffff
    .word 0xffffffff
