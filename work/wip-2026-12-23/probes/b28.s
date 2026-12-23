.arm
.syntax unified
.global _start
@ b28: ONE child owns PI(chain). MAIN blocks in LOCK_PI(chain) on it. No second child.
@   If SURVIVES  -> "owner=child, blocker=main" is safe; the killer needs a second CHILD.
@   If DIES      -> "owner=child + any blocked sibling" (incl. main) is fatal.
@ data: 08 chain 0c mmap 10 pidW 14 Wlock 18 marker 1c mainlock 40 Wowns 34 stacks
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
    cmp r2, #0x100
    bne 1b
    str r11, [r11, #0x0c]
    mov r0, #0
    movw r1, #0x0000
    movt r1, #0x0004
    mov r2, #3
    mov r3, #0x22
    mvn r4, #0
    mov r5, #0
    stmdb sp!, {r4, r5}
    mov r7, #192
    svc #0
    add sp, sp, #8
    mov r10, r0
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
    beq ch
    str r0, [r11, #0x10]
    @ main waits for child to own chain
mw: ldr r3, [r11, #0x40]
    cmp r3, #1
    bne mw
    @ main blocks in LOCK_PI(chain) on the child-owned lock
    add r0, r11, #0x08
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x1c]
    @ if it returns (child unlocked), report
    mov r3, #0x99
    str r3, [r11, #0x18]
    mov r0, r11
    pop {r4-r11, pc}
ch: add r0, r11, #0x08
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x14]
    mov r2, #1
    str r2, [r11, #0x40]
    @ child holds lock forever (spin); main is blocked on it
w:  ldr r6, [r11, #0x120]
    add r6, r6, #1
    str r6, [r11, #0x120]
    b w
