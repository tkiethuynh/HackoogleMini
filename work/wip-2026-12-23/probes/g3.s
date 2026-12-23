.arm
.syntax unified
.global _start
@ g3: place 8 group gids into the visible readout window at 0x30..0x4c so base_wide prints them.
@   base_wide reads offsets 0x0c,0x10,...,0x34 (step 4, up to 0x34). That's 0x30 and 0x34 visible.
@   So put gid[0] at 0x30, gid[1] at 0x34. Also getresgid egid -> 0x28, getuid->0x2c not needed.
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
    @ getgroups(32, buf@0x80)
    mov r0, #32
    add r1, r11, #0x80
    mov r7, #80
    svc #0
    @ copy first two gids into 0x30 and 0x34
    ldr r2, [r11, #0x80]
    str r2, [r11, #0x30]
    ldr r2, [r11, #0x84]
    str r2, [r11, #0x34]
    @ also store count at 0x0c (base_wide prints 0x0c)
    str r0, [r11, #0x0c]
    mov r0, r11
    pop {r4-r11, pc}
