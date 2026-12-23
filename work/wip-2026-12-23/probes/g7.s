.arm
.syntax unified
.global _start
@ g7: REAL 3-thread trigger with a RETURNING readout. Op numbers correct (11/12).
@   W(0x10000): LOCK_PI(chain) -> own chain; flag40; wait44; WAIT_REQUEUE_PI(wait,ts=+2s,target)
@   O(0x30000): LOCK_PI(target) -> own target; flag48; wait40; flag44; LOCK_PI(chain)->blocks
@   MAIN: spawn W,O; wait 40,48,44; 250ms settle; CMP_REQUEUE_PI(wait,1,1,target,0);
@         store ret@0x28; store 0x99@0x18; RETURN readout.
@ data: 00ts? no: 00 wait 04 target 08 chain 0c mmap 10 pidW 14 pidO 18 marker
@   1c Wlock 20 Wwait 24 Olockt 2c Olockchain 28 requeue_ret
@   40 Wowns 44 Ochain 48 Otarget 4c Wwaiting 60 ts 34 stacks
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
    str r11, [r11, #0x0c]
    @ absolute deadline: CLOCK_MONOTONIC ~ uptime; use tv_sec = 100000 (far future)
    mov r3, #0
    str r3, [r11, #0x60]
    movw r3, #0x86A0
    movt r3, #0x0001
    str r3, [r11, #0x64]
    mov r0, #0
    movw r1, #0x0000
    movt r1, #0x0006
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
    @ clone W 0x10000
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
    @ clone O 0x30000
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
    b main_go
dispatch:
    mov r2, sp
    movw r3, #0x0000
    movt r3, #0x0002
    add r3, r3, r10
    cmp r2, r3
    blo role_W
    b role_O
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
    add r3, r11, #0x60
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
main_go:
mw: ldr r3, [r11, #0x40]
    cmp r3, #1
    bne mw
    ldr r3, [r11, #0x48]
    cmp r3, #1
    bne mw
    ldr r3, [r11, #0x44]
    cmp r3, #1
    bne mw
    @ 250ms settle (relative nanosleep)
    mov r3, #0
    str r3, [r11, #0x68]
    movw r3, #0xB280
    movt r3, #0x0EE6
    str r3, [r11, #0x6c]
    add r0, r11, #0x68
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
    mov r3, #0x99
    str r3, [r11, #0x18]
    mov r0, r11
    pop {r4-r11, pc}
