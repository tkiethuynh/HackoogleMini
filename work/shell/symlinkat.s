.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    ldr r0, =path_target
    mov r1, #-100
    ldr r2, =path_link
    mov r7, #331
    svc #0
    pop {r4-r11, pc}
.balign 4
path_target:
    .asciz "/data/chrome/testfile.txt"
path_link:
    .asciz "/data/chrome/symlink_test"
