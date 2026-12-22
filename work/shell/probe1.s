.arm
.syntax unified
.global _start
_start:
    push {r4-r11, lr}
    ldr r10, bufptr
    @ memfd_create("memfd", 0)
    ldr r0, =memfd_name
    mov r1, #0
    mov r7, #385
    svc #0
    str r0, [r10, #0]
    @ socket(AF_INET, SOCK_STREAM, 0)
    mov r0, #2
    mov r1, #1
    mov r2, #0
    mov r7, #281
    svc #0
    str r0, [r10, #4]
    @ symlinkat("/data/chrome/testfile.txt", AT_FDCWD, "/data/chrome/symlink_test")
    ldr r0, =path_testfile
    mov r1, #-100
    ldr r2, =path_symlink
    mov r7, #331
    svc #0
    str r0, [r10, #8]
    @ linkat(AT_FDCWD, "/data/chrome/testfile.txt", AT_FDCWD, "/data/chrome/hardlink_test", 0)
    mov r0, #-100
    ldr r1, =path_testfile
    mov r2, #-100
    ldr r3, =path_hardlink
    mov r4, #0
    mov r7, #330
    svc #0
    str r0, [r10, #12]
    @ mkdirat(AT_FDCWD, "/data/chrome/mkdir_test", 0755)
    mov r0, #-100
    ldr r1, =path_mkdir
    mov r2, #0755
    mov r7, #323
    svc #0
    str r0, [r10, #16]
    @ unlinkat(AT_FDCWD, "/data/chrome/unlink_test", 0)
    mov r0, #-100
    ldr r1, =path_unlink
    mov r2, #0
    mov r7, #328
    svc #0
    str r0, [r10, #20]
    @ renameat(AT_FDCWD, "/data/chrome/ren_a", AT_FDCWD, "/data/chrome/ren_b")
    mov r0, #-100
    ldr r1, =path_ren_a
    mov r2, #-100
    ldr r3, =path_ren_b
    mov r7, #329
    svc #0
    str r0, [r10, #24]
    @ chmod("/data/chrome/testfile.txt", 0644)
    ldr r0, =path_testfile
    mov r1, #0644
    mov r7, #15
    svc #0
    str r0, [r10, #28]
    @ stat("/data/chrome/testfile.txt", buf)
    ldr r0, =path_testfile
    add r1, r10, #0x80
    mov r7, #106
    svc #0
    str r0, [r10, #32]
    @ access("/data/chrome/testfile.txt", F_OK)
    ldr r0, =path_testfile
    mov r1, #0
    mov r7, #33
    svc #0
    str r0, [r10, #36]
    @ readlink("/data/chrome/testfile.txt", buf, 100)
    ldr r0, =path_testfile
    add r1, r10, #0x80
    mov r2, #100
    mov r7, #85
    svc #0
    str r0, [r10, #40]
    @ name_to_handle_at(AT_FDCWD, path, handle, mount_id, 0)
    mov r0, #-100
    ldr r1, =path_testfile
    add r2, r10, #0x80
    add r3, r10, #0xc0
    mov r4, #0
    mov r7, #370
    svc #0
    str r0, [r10, #44]
    @ getrandom(buf, 16, 0)
    add r0, r10, #0x80
    mov r1, #16
    mov r2, #0
    mov r7, #384
    svc #0
    str r0, [r10, #48]
    mov r0, #0
    pop {r4-r11, pc}
.balign 4
bufptr:
    .word 0xdeadbeef
memfd_name:
    .asciz "memfd"
path_testfile:
    .asciz "/data/chrome/testfile.txt"
path_symlink:
    .asciz "/data/chrome/symlink_test"
path_hardlink:
    .asciz "/data/chrome/hardlink_test"
path_mkdir:
    .asciz "/data/chrome/mkdir_test"
path_unlink:
    .asciz "/data/chrome/unlink_test"
path_ren_a:
    .asciz "/data/chrome/ren_a"
path_ren_b:
    .asciz "/data/chrome/ren_b"
