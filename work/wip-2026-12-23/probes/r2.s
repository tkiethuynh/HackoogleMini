.arm
.syntax unified
.global _start
@ r2: main takes LOCK_PI(chain) [uncontended], clones ONE CLONE_THREAD child that parks
@     (child never touches its own stack; only data page), main stores markers and RETURNS.
@   Brackets f1 (same but main PARKS -> died). If r2 returns with out data, "PI held +
@   live clone + RETURN" survives and f1's death is park-specific.
@ data: 08 chain 0c mmap 10 clone_ret 14 lock_ret 18 marker 1c child_flag 20 child_ctr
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
    @ LOCK_PI(chain)
    add r0, r11, #0x08
    mov r1, #6
    mov r2, #0
    mov r3, #0
    mov r4, #0
    mov r5, #0
    mov r7, #240
    svc #0
    str r0, [r11, #0x14]
    @ clone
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
    mov r3, #0x99
    str r3, [r11, #0x18]
    mov r0, r11
out:
    pop {r4-r11, pc}
ch: movw r8, #0xBEEF
    movt r8, #0xDEAD
    str r8, [r11, #0x1c]
    mov r5, #0
1:  add r5, r5, #1
    str r5, [r11, #0x20]
    b 1b
