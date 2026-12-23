.arm
.syntax unified
.global _start
@ shm3: ONLY syscall 194. Is it still permitted+non-fatal (as F92 claimed), or fatal?
_start:
    push {r4-r11, lr}
    mov r0, #0
    movw r1, #0x1000
    movw r2, #0x01b6
    mov r3, #0
    mov r7, #194
    svc #0
    pop {r4-r11, pc}
