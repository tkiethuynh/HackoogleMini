.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    adr r4, sh_path
    adr r5, dash_c
    adr r6, cmd
    sub sp, sp, #16
    str r4, [sp, #0]
    str r5, [sp, #4]
    str r6, [sp, #8]
    mov r0, #0
    str r0, [sp, #12]
    mov r0, r4
    mov r1, sp
    mov r2, #0
    mov r7, #11
    svc #0
    add sp, sp, #16
    pop {r4-r11, pc}
.balign 4
sh_path:
    .asciz "/bin/sh"
dash_c:
    .asciz "-c"
cmd:
    .asciz "echo EXEC_OK > /data/chrome/exec_ok.txt"
