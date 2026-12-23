.arm
.syntax unified
.global _start
@ ipc1: CORRECT ARM 3.8 SysV path = sys_ipc (117) with SHMGET call code 14.
@   sys_ipc(call=14, key=IPC_PRIVATE=0, size=4096, shmflg=IPC_CREAT|0666=0x1b6, ptr=0, fifth=0)
@ Expect a real shmid (>=0) if permitted.
_start:
    push {r4-r11, lr}
    mov r0, #14
    mov r1, #0
    movw r2, #0x1000
    movw r3, #0x01b6
    mov r4, #0
    mov r5, #0
    mov r7, #117
    svc #0
    pop {r4-r11, pc}
