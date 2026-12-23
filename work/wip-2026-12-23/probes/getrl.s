.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    sub sp, sp, #16
    mov r0, r0
    mov r0, #4              @ RLIMIT_CORE? use pid-based: prlimit64(0,4,&old,0)
    @ prlimit64(pid, resource, new, old) = syscall 369 on arm EABI
    mov r0, #0              @ pid 0 = self
    mov r1, #4              @ RLIMIT_CORE
    mov r2, #0              @ new = NULL
    mov r3, sp              @ old -> stack
    movw r7, #369
    svc #0
    ldr r1, [sp]            @ rlim_cur
    mov r0, r1
    add sp, sp, #16
    pop {r4-r11, pc}
