.arm
.syntax unified
.global _start
@ nr194: discriminator for what syscall 194 actually is.
@   ftruncate64(fd=999, len=0) -> EBADF (-9) if 194 is ftruncate64
@   anything else             -> different errno
_start:
    push {r4-r11, lr}
    mov r0, #999
    mov r1, #0
    mov r7, #194
    svc #0
    pop {r4-r11, pc}
