.arm
.syntax unified
.global _start
@ nc: NEGATIVE CONTROL for g2's discriminator. Unconditionally kill(0,SIGKILL).
@   If this DIES (expected per F86 kill=SIGSYS-fatal), then g2's 4/4 survival
@   proves the beq (ret==-EDEADLK) was taken, since the else-branch kill would die.
_start:
    push {r4-r11, lr}
    mov r0, #0
    mov r1, #9
    mov r7, #37
    svc #0
    mov r4, #0
1:  add r4, r4, #1
    b 1b
