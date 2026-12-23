.arm
.syntax unified
.global _start
@ shm1: SHMGET with realistic valid args. 194 is NOT shmget on ARM (that was a wrong guess).
@ Probe BOTH candidate numbers with valid args and see which reaches the kernel.
@   ARM 3.8:  shmget = 394 via __NR_shmget? sys_ipc = 117 (legacy multiplexer)
@ res: +0x0c mmap  +0x10 sys194  +0x14 sys394  +0x18 sys117
_start:
    push {r4-r11, lr}
    mov r0, #0
    movw r1, #0x4000
    mov r2, #3
    mov r3, #0x22
    mvn r4, #0
    mov r5, #0
    stmdb sp!, {r4, r5}
    mov r7, #192
    svc #0
    add sp, sp, #8
    mov r11, r0
    mov r2, #0
    mov r3, #8
1:  str r2, [r11, r2]
    add r2, r2, #4
    subs r3, r3, #1
    bne 1b
    str r11, [r11, #0x0c]
    @ syscall 194 with shmget-ish args (IPC_PRIVATE=0, size=4096, flags=0x1b6)
    mov r0, #0
    movw r1, #0x1000
    movw r2, #0x01b6
    mov r3, #0
    mov r7, #194
    svc #0
    str r0, [r11, #0x10]
    @ syscall 394 (possible __NR_shmget on newer ARM) same args
    mov r0, #0
    movw r1, #0x1000
    movw r2, #0x01b6
    mov r3, #0
    mov r7, #394
    svc #0
    str r0, [r11, #0x14]
    @ syscall 117 = sys_ipc(0, SHMGET=14, key=0, size=4096, shmflg=0x1b6, ...)
    mov r0, #0
    mov r1, #14
    mov r2, #0
    movw r3, #0x1000
    movw r4, #0x01b6
    mov r5, #0
    mov r7, #117
    svc #0
    str r0, [r11, #0x18]
    mov r0, r11
    pop {r4-r11, pc}
