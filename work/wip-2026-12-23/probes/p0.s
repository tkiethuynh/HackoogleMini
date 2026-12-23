.arm
.syntax unified
.global _start
@ p0: PURE PARK, single thread, no clone, no futex.
@   A parked probe wedges the JS thread; CDP /json stays 200 => first_bad=never.
@   This is the harness's "park" signature. If THIS shows first_bad, the harness misreads parks.
_start:
    push {r4-r11, lr}
    mov r4, #0
1:  add r4, r4, #1
    b 1b
