.arm
.syntax unified
.global _start
@ g2: getgroups(32, buf) -> 18 = count; then copy gids into 20..; also getresgid.
@   ARM: getgroups=80, getresgid=171, getresuid=165
@   data: 80=gbuf(32*4=128 bytes at 0x80); 18=count; 1c=rgid; 20=egid; 24=sgid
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
    @ clear
    mov r2, #0
    mov r3, #0
1:  str r3, [r11, r2]
    add r2, r2, #4
    cmp r2, #0x100
    bne 1b
    @ getgroups(32, buf@0x80)
    mov r0, #32
    add r1, r11, #0x80
    mov r7, #80
    svc #0
    str r0, [r11, #0x18]
    @ getresgid(&rgid,&egid,&sgid)
    add r0, r11, #0x1c
    add r1, r11, #0x20
    add r2, r11, #0x24
    mov r7, #171
    svc #0
    mov r0, r11
    pop {r4-r11, pc}
