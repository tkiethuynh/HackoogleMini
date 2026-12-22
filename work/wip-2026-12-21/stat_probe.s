.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    sub sp, sp, #8
    adr r0, path
    adr r1, buf
    mov r7, #195
    svc #0
    ldr r0, [r1, #24]
    add sp, sp, #8
    pop {r4-r11,pc}
.balign 4
path:
    .asciz "/tmp/minidump-assistant-pid-1909-started-27-crashed-25930.dmp"
.balign 4
buf:
    .space 128
