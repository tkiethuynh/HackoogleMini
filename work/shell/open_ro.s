.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    adr r0, path
    mov r1, #0
    mov r2, #0
    mov r7, #5
    svc #0
    pop {r4-r11, pc}
.balign 4
path:
    .asciz "/data/chrome/testfile.txt"
