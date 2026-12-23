.arm
.syntax unified
.global _start
@ g4: getgroups into visible window; print count at 0x0c, and gids at 0x10..0x34 (9 slots).
@   visible offsets base_wide: 0x0c,10,14,18,1c,20,24,28,2c,30,34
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
    @ zero window
    mov r2, #0
    mov r3, #0
1:  str r3, [r11, r2]
    add r2, r2, #4
    cmp r2, #0x200
    bne 1b
    @ getgroups(32, buf@0x100)
    mov r0, #32
    add r1, r11, #0x100
    mov r7, #80
    svc #0
    cmp r0, #0
    blt done
    str r0, [r11, #0x0c]
    @ copy up to 10 gids to 0x10..0x34
    mov r4, #0
cp: cmp r4, #10
    bge done
    cmp r4, r0
    bge done
    add r2, r11, #0x100
    ldr r3, [r2, r4, lsl #2]
    add r5, r11, #0x10
    str r3, [r5, r4, lsl #2]
    add r4, r4, #1
    b cp
done:
    mov r0, r11
    pop {r4-r11, pc}
