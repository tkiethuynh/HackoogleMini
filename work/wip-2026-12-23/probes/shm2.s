.arm
.syntax unified
.global _start
@ shm2: ONLY syscall 394 (candidate __NR_shmget on this ARM kernel). Nothing else.
@ If renderer dies -> 394 is filtered (SIGSYS). If it returns -> 394 is shmget and permitted.
_start:
    push {r4-r11, lr}
    mov r0, #0
    movw r1, #0x1000
    movw r2, #0x01b6
    mov r3, #0
    mov r7, #394
    svc #0
    @ return the raw result in r0 (sign-extended by JS reader)
    pop {r4-r11, pc}
