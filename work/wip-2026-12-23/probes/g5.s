.arm
.syntax unified
.global _start
@ g5: g1 with the requeuer MOVED TO A CHILD and MAIN RETURNS the readout.
@   W (stack 0x10000): LOCK_PI(chain); flag40; wait44; WAIT_REQUEUE_PI(wait,target)
@   O (stack 0x30000): LOCK_PI(target); flag48; wait40; flag44; LOCK_PI(chain) [blocks]
@   R (stack 0x50000): wait 40&48&44; 300ms; CMP_REQUEUE_PI; store ret at 0x28; flag50; park
@   MAIN: first-spawner; wait flag50; store 0x99 at 0x18; return readout.
@ data: 00 wait 04 target 08 chain 0c mmap 10 pidW 14 pidO 18 marker
@   1c W lock 20 W wait 24 O lockt 28 R requeue 2c O lockchain
@   40 Wowns 44 Ochain 48 Otarget 4c Wwaiting 50 Rdone
@   60 ts 110 Whb 120 Ohb 130 Rhb 34 stacks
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
    mov r2, #0
    mov r3, #0
1:  str r3, [r11, r2]
    add r2, r2, #4
    cmp r2, #0x400
    bne 1b
    mov r0, #0
    movw r1, #0x0000
    movt r1, #0x0008
    mov r2, #3
    mov r3, #0x22
    mvn r4, #0
    mov r5, #0
    stmdb sp!, {r4, r5}
    mov r7, #192
    svc #0
    add sp, sp, #8
    mov r10, r0
    str r10, [r11, #0x34]
    @ clone W (0x10000)
    movw r0, #0x0f00
    movt r0, #0x003d
    movw r1, #0x0000
    movt r1, #0x0001
    add r1, r1, r10
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq dispatch
    str r0, [r11, #0x10]
    @ clone O (0x30000)
    movw r0, #0x0f00
    movt r0, #0x003d
    movw r1, #0x0000
    movt r1, #0x0003
    add r1, r1, r10
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq dispatch
    str r0, [r11, #0x14]
    @ clone R (0x50000)
    movw r0, #0x0f00
    movt r0, #0x003d
    movw r1, #0x0000
    movt r1, #0x0005
    add r1, r1, r10
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    cmp r0, #0
    beq dispatch
    str r0, [r11, #0x38]
    b main_wait

dispatch:
    mov r2, sp
    movw r3, #0x0000
    movt r3, #0x0002
    add r3, r3, r10
    cmp r2, r3
    blo role_W
    movw r3, #0x0000
    movt r3, #0x0004
    add r3, r3, r10
    cmp r2, r3
    blo role_O
    b role_R

role_W:
    add r0, r11, #0x08
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x1c]
    mov r2, #1
    str r2, [r11, #0x40]
w_wait_o:
    ldr r3, [r11, #0x44]
    cmp r3, #1
    bne w_wait_o
    mov r2, #1
    str r2, [r11, #0x4c]
    add r0, r11, #0x00
    mov r1, #11
    mov r2, #0
    mov r3, #0
    add r4, r11, #0x04
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x20]
w_loop:
    ldr r4, [r11, #0x114]
    add r4, r4, #1
    str r4, [r11, #0x114]
    b w_loop

role_O:
    add r0, r11, #0x04
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x24]
    mov r2, #1
    str r2, [r11, #0x48]
o_wait_w:
    ldr r3, [r11, #0x40]
    cmp r3, #1
    bne o_wait_w
    mov r2, #1
    str r2, [r11, #0x44]
    add r0, r11, #0x08
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x2c]
o_loop:
    ldr r5, [r11, #0x124]
    add r5, r5, #1
    str r5, [r11, #0x124]
    b o_loop

role_R:
r_wait:
    ldr r3, [r11, #0x40]
    cmp r3, #1
    bne r_wait
    ldr r3, [r11, #0x48]
    cmp r3, #1
    bne r_wait
    ldr r3, [r11, #0x44]
    cmp r3, #1
    bne r_wait
    @ 300ms
    mov r3, #0
    str r3, [r11, #0x60]
    movw r3, #0xE100
    movt r3, #0x11E1
    str r3, [r11, #0x64]
    add r0, r11, #0x60
    mov r1, #0
    mov r7, #162
    svc #0
    add r0, r11, #0x00
    mov r1, #12
    mov r2, #1
    mov r3, #1
    add r4, r11, #0x04
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x28]
    mov r2, #1
    str r2, [r11, #0x50]
r_loop:
    ldr r6, [r11, #0x134]
    add r6, r6, #1
    str r6, [r11, #0x134]
    b r_loop

main_wait:
    mov r7, #0
mw: ldr r3, [r11, #0x50]
    cmp r3, #1
    beq mw_done
    add r7, r7, #1
    cmp r7, #0x4000000
    blt mw
mw_done:
    mov r3, #0x99
    str r3, [r11, #0x18]
    mov r0, r11
    pop {r4-r11, pc}
