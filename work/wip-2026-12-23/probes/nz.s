.arm
.syntax unified
.global _start
@ nz: NEGATIVE CONTROL v2. Guaranteed NULL-store => SIGSEGV => renderer death.
@   Validates that an in-shellcode fault DOES show as CDP death in this harness.
_start:
    push {r4-r11, lr}
    mov r3, #0
    str r3, [r3]
    mov r4, #0
1:  add r4, r4, #1
    b 1b
