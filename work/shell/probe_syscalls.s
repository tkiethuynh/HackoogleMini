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
    @ fork()
    mov r7, #2
    svc #0
    str r0, [r10, #52]
    cmp r0, #0
    beq child_exit
    @ vfork()
    mov r7, #190
    svc #0
    str r0, [r10, #56]
    cmp r0, #0
    beq child_exit
    @ pipe2(pipefd, 0)
    add r0, r10, #0x80
    mov r1, #0
    mov r7, #359
    svc #0
    str r0, [r10, #60]
    @ eventfd2(0, 0)
    mov r0, #0
    mov r1, #0
    mov r7, #356
    svc #0
    str r0, [r10, #64]
    @ timerfd_create(CLOCK_MONOTONIC, 0)
    mov r0, #1
    mov r1, #0
    mov r7, #350
    svc #0
    str r0, [r10, #68]
    @ epoll_create1(0)
    mov r0, #0
    mov r7, #357
    svc #0
    str r0, [r10, #72]
    @ dup(0)
    mov r0, #0
    mov r7, #41
    svc #0
    str r0, [r10, #76]
    @ fcntl(0, F_GETFD)
    mov r0, #0
    mov r1, #1
    mov r7, #55
    svc #0
    str r0, [r10, #80]
    @ getcwd(buf, 100)
    add r0, r10, #0x80
    mov r1, #100
    mov r7, #183
    svc #0
    str r0, [r10, #84]
    @ uname(buf)
    add r0, r10, #0x80
    mov r7, #122
    svc #0
    str r0, [r10, #88]
    @ clock_gettime(CLOCK_MONOTONIC, buf)
    mov r0, #1
    add r1, r10, #0x80
    mov r7, #263
    svc #0
    str r0, [r10, #92]
    @ gettimeofday(buf, NULL)
    add r0, r10, #0x80
    mov r1, #0
    mov r7, #78
    svc #0
    str r0, [r10, #96]
    @ setpriority(PRIO_PROCESS, 0, 0)
    mov r0, #0
    mov r1, #0
    mov r2, #0
    mov r7, #97
    svc #0
    str r0, [r10, #100]
    @ sched_getaffinity(0, 128, buf)
    mov r0, #0
    mov r1, #128
    add r2, r10, #0x80
    mov r7, #242
    svc #0
    str r0, [r10, #104]
    @ brk(0)
    mov r0, #0
    mov r7, #45
    svc #0
    str r0, [r10, #108]
    @ mmap2(NULL, 4096, PROT_READ|PROT_WRITE, MAP_PRIVATE|MAP_ANONYMOUS, -1, 0)
    mov r0, #0
    mov r1, #4096
    mov r2, #3
    mov r3, #0x22
    mov r4, #-1
    mov r5, #0
    mov r7, #192
    svc #0
    str r0, [r10, #112]
    @ mprotect(addr, 4096, PROT_READ|PROT_WRITE|PROT_EXEC)
    mov r1, #4096
    mov r2, #7
    mov r7, #125
    svc #0
    str r0, [r10, #116]
    @ munmap(addr, 4096)
    mov r1, #4096
    mov r7, #91
    svc #0
    str r0, [r10, #120]
    mov r0, #0
    pop {r4-r11, pc}
child_exit:
    mov r0, #0
    mov r7, #1
    svc #0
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
