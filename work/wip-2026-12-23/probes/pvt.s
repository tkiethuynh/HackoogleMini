.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    sub sp, sp, #8
    mov r0, #0              @ pid 0 -> EINVAL if permitted, EPERM if blocked
    mov r1, #0
    mov r2, #0
    mov r3, #0
    mov r5, #0
    str r5, [sp, #0]
    str r5, [sp, #4]
    movw r7, #362          @ process_vm_writev
    svc #0
    add sp, sp, #8
    pop {r4-r11, pc}
