.arm
.syntax unified
.global _start
_start:
    push {r4-r11,lr}
    sub sp, sp, #8
    adr r0, old
    adr r1, new
    mov r7, #38
    svc #0
    add sp, sp, #8
    pop {r4-r11,pc}
.balign 4
old:
    .asciz "/tmp/minidump-assistant-pid-1909-started-27-crashed-25930.dmp"
new:
    .asciz "/data/chrome/md1909"
