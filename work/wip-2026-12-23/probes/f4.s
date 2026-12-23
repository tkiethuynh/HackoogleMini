.arm
.syntax unified
.global _start
@ f4: parent LOCK_PI(chain), clone child; child sets done flag then EXITS; parent waits
@     for done, then loops. NO live sibling at park time (child exited). PI held throughout.
@     Discriminator: f1 (live child parks) DIED. Does f4 (child exits) survive?
@       survive => "PI held + LIVE sibling" is the fatal combo
@       die     => "PI held + any clone/teardown" is fatal
@ data: 08 chain 0c mmap 10 clone_ret 18 parent_ctr 1c lockret 20 child_done 24 child_ctr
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
    str r11, [r11, #0x0c]
    add r0, r11, #0x08
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x1c]
    movw r0, #0x0f00
    movt r0, #0x003d
    movw r1, #0x0000
    movt r1, #0x0002
    add r1, r1, r11
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq ch
    str r0, [r11, #0x10]
    @ wait for child_done==1
pw: ldr r3, [r11, #0x20]
    cmp r3, #1
    bne pw
pp: mov r4, #0
pl: add r4, r4, #1
    str r4, [r11, #0x18]
    b pl
ch: mov r5, #0
1:  add r5, r5, #1
    str r5, [r11, #0x24]
    cmp r5, #1000
    blt 1b
    mov r3, #1
    str r3, [r11, #0x20]
    mov r0, #0
    mov r7, #1
    svc #0
    b ch
