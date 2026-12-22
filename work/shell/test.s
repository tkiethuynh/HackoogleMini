.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    mov r0, #-100
    ldr r1, =path_testfile
    sub sp, sp, #256
    mov r2, sp
    add r3, sp, #128
    mov r4, #0
    mov r7, #370
    svc #0
    add sp, sp, #256
    pop {r4-r11, pc}
.balign 4
path_testfile: .asciz "/data/chrome/testfile.txt"
