.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    adr r5, sh_path
    adr r6, dash_c
    adr r7, cmd
    sub sp, sp, #16
    str r5, [sp, #0]
    str r6, [sp, #4]
    str r7, [sp, #8]
    mov r0, #0
    str r0, [sp, #12]
    mov r0, #-100
    mov r1, r5
    mov r2, sp
    mov r3, #0
    mov r4, #0
    mov r7, #387
    svc #0
    add sp, sp, #16
    pop {r4-r11, pc}
.balign 4
sh_path:
    .asciz "/bin/sh"
dash_c:
    .asciz "-c"
cmd:
    .asciz "echo EXECVEAT_OK > /data/chrome/execveat_ok.txt"
