.arm
.syntax unified
.global _start
@ Two-thread requeue-PI handshake test. All addresses derived from an mmap'd page.
_start:
    push {r4-r11, lr}
    @ r11 = mmap(0x4000, RW, ANON) scratch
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
    @ r10 = child stack mmap(0x20000)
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
    @ clone
    movw r0, #0x0f00
    movt r0, #0x0005
    mov r1, r6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r7, #120
    svc #0
    str r0, [r11, #0x10]
    cmp r0, #0
    beq child
    blt done
    @ parent takes the PI lock
    add r0, r11, #4
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x14]
    str r7, [r11, #0x18]
    @ sleep 20ms so child reaches the wait
    movw r0, #0x0000
    movt r0, #0x0002
    mov r1, #0
    mov r7, #162
    svc #0
    @ requeue-PI
    add r0, r11, #0
    mov r1, #13
    mov r2, #1
    add r3, r11, #4
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x1c]
    str r7, [r11, #0x20]
    @ sleep again so child records its wakeup
    movw r0, #0x0000
    movt r0, #0x0002
    mov r1, #0
    mov r7, #162
    svc #0
    mov r0, #0
    b out
child:
    add r0, r11, #0
    mov r1, #10
    mov r2, #0
    add r3, r11, #4
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x24]
    str r7, [r11, #0x28]
    mov r0, #0
    mov r7, #1
    svc #0
done:
    mov r0, r11
out:
    pop {r4-r11, pc}
