.arm
.syntax unified
.global _start
@ d1: CHILD-ONLY requeue discrimination.
@   parent clones CLONE_THREAD child, then parks in nanosleep(30s) and records its own survival.
@   child does FUTEX_CMP_REQUEUE (op 4) then parks in nanosleep(30s) writing heartbeats.
@ res map (from base): 0c mmap  10 clone_ret  14 REQUEUE_RET  18 CHILD_HB  1c PARENT_OUT
@ If the mm is killed: no PARENT_OUT. If only the child is killed: parent still writes PARENT_OUT
@ but CHILD_HB stops advancing.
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
    mov r3, #16
1:  str r2, [r11, r2]
    add r2, r2, #4
    subs r3, r3, #1
    bne 1b
    str r11, [r11, #0x0c]
    @ parent park: 1s per heartbeat iteration
    mov r2, #1
    str r2, [r11, #0x110]
    mov r2, #0
    str r2, [r11, #0x114]
    @ child park: 30s
    mov r2, #30
    str r2, [r11, #0x120]
    mov r2, #0
    str r2, [r11, #0x124]
    @ child stack
    mov r0, #0
    movw r1, #0x0000
    movt r1, #0x0002
    mov r2, #3
    mov r3, #0x22
    mvn r4, #0
    mov r5, #0
    stmdb sp!, {r4, r5}
    mov r7, #192
    svc #0
    add sp, sp, #8
    mov r10, r0
    movw r6, #0x0000
    movt r6, #0x0002
    add r6, r10, r6
    movw r0, #0x0f00
    movt r0, #0x003d
    mov r1, r6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    str r0, [r11, #0x10]
    cmp r0, #0
    beq child
    @ ---- PARENT: sleep 30s, then write PARENT_OUT heartbeat and return
    mov r4, #0
parenthb:
    add r0, r11, #0x110
    mov r1, #0
    mov r7, #162
    svc #0
    add r4, r4, #1
    @ rewrite the timespec: sleep 1s at a time so we emit several heartbeats
    str r4, [r11, #0x1c]
    cmp r4, #30
    blt parenthb
    mov r0, r11
    b out
child:
    @ ---- CHILD: requeue op 4, record return, then heartbeat
    add r0, r11, #0
    mov r1, #4
    mov r2, #0
    mov r3, #1
    add r4, r11, #4
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x14]
    mov r8, #0
childhb:
    mov r2, #1
    str r2, [r11, #0x120]
    mov r2, #0
    str r2, [r11, #0x124]
    add r0, r11, #0x120
    mov r1, #0
    mov r7, #162
    svc #0
    add r8, r8, #1
    str r8, [r11, #0x18]
    cmp r8, #30
    blt childhb
    mov r0, r11
    b out
out:
    pop {r4-r11, pc}
