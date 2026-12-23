.arm
.syntax unified
.global _start
@ BISECT 6: settle F108's ambiguity — does the cloned child actually execute?
@ clone(CLONE_THREAD) -> child writes 0xDEADBEEF then increments a counter then parks.
@ Parent sleeps 150ms (so the child has ample time), then returns the page.
@ res: +0x0c mmap  +0x10 clone_ret  +0x14 child_magic  +0x18 child_counter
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
    @ child park 120s at +0x100 ; parent 150ms at +0x110
    movw r3, #0x1d80
    movt r3, #0x0007
    str r2, [r11, #0x100]
    str r3, [r11, #0x104]
    movw r3, #0x0000
    movt r3, #0x0003
    str r2, [r11, #0x110]
    str r3, [r11, #0x114]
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
    @ parent: sleep 150ms letting the child prove itself
    add r0, r11, #0x110
    mov r1, #0
    mov r7, #162
    svc #0
    mov r0, r11
    b out
child:
    movw r8, #0xbeef
    movt r8, #0xdead
    str r8, [r11, #0x14]
    mov r9, #0
2:  add r9, r9, #1
    str r9, [r11, #0x18]
    movw r3, #0x4000
    movt r3, #0x0000
    cmp r9, r3
    blt 2b
    @ park
3:  add r0, r11, #0x100
    mov r1, #0
    mov r7, #162
    svc #0
    b 3b
out:
    pop {r4-r11, pc}
