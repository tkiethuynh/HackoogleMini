.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    sub sp, sp, #32
    ldr r0, =str_dumpstate
    str r0, [sp, #0]
    ldr r0, =str_z
    str r0, [sp, #4]
    ldr r0, =str_w
    str r0, [sp, #8]
    ldr r0, =str_test
    str r0, [sp, #12]
    ldr r0, =str_o
    str r0, [sp, #16]
    ldr r0, =str_out
    str r0, [sp, #20]
    mov r0, #0
    str r0, [sp, #24]
    mov r0, #-100
    ldr r1, =str_path
    mov r2, sp
    mov r3, #0
    mov r4, #0
    mov r7, #387
    svc #0
    add sp, sp, #32
    pop {r4-r11, pc}
.balign 4
str_path: .asciz "/chrome/dumpstate"
str_dumpstate: .asciz "dumpstate"
str_z: .asciz "-z"
str_w: .asciz "-w"
str_test: .asciz "test"
str_o: .asciz "-o"
str_out: .asciz "/data/chrome/ds_test"
