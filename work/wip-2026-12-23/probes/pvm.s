.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    sub sp, sp, #8
    mov r7, #20             @ getpid
    svc #0
    mov r4, r0
    @ process_vm_readv(pid, liov, licnt, riov, ricnt, flags): r0-r3 + stack
    mov r0, r4
    mov r1, #0
    mov r2, #0
    mov r3, #0
    mov r5, #0
    str r5, [sp, #0]        @ ricnt = 0
    str r5, [sp, #4]        @ flags = 0
    movw r7, #361
    svc #0
    add sp, sp, #8
    pop {r4-r11, pc}
