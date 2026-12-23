.arm
.syntax unified
.global _start
@ s5: pipe(2) then write(8 bytes) then read back. Validates pipe fds usable.
@   data: 40 fds[2] 48 buf 18=pipe_ret 1c=write_ret 20=read_ret 24=read_val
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
    add r0, r11, #0x40
    mov r7, #42
    svc #0
    str r0, [r11, #0x18]
    cmp r0, #0
    bne done
    @ write(pipefd[1], &val, 4)
    ldr r0, [r11, #0x44]
    movw r3, #0x1234
    movt r3, #0xABCD
    str r3, [r11, #0x48]
    add r1, r11, #0x48
    mov r2, #4
    mov r7, #4
    svc #0
    str r0, [r11, #0x1c]
    @ read(pipefd[0], &buf2, 4)
    ldr r0, [r11, #0x40]
    add r1, r11, #0x4c
    mov r2, #4
    mov r7, #3
    svc #0
    str r0, [r11, #0x20]
    ldr r3, [r11, #0x4c]
    str r3, [r11, #0x24]
done:
    mov r0, r11
    pop {r4-r11, pc}
