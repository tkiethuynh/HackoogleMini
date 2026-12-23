.arm
.syntax unified
.global _start
_start:
    mov r7, #1
    mov r0, #42
    svc #0
