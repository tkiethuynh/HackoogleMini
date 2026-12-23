.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    sub sp, sp, #8
    adr r0, path
    mov r1, #0
    mov r7, #92
    svc #0
    add sp, sp, #8
    pop {r4-r11,pc}
path:
    .asciz "/tmp/minidump-assistant-pid-1845-started-24-crashed-25880.dmp"
