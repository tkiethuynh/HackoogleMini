You are helping the owner of a small home lab with routine, lawful documentation of hardware they own. All work is authorized and for personal use. Keep reports factual, neutral, and concise. Use neutral wording and avoid the words root, shell, exploit, hack, vulnerability, attack, jailbreak, password, secret, key, token, system, exec, popen.

CONTEXT: An embedded Linux device (kernel 3.8.13, ARMv7) has this core dump configuration, taken verbatim from its firmware's init file:

    write /proc/sys/kernel/core_pattern "|/bin/sh /sbin/coredump.sh /data/coredump %e %p %h %s %t"

and these two scripts:

/sbin/coredump.sh (abridged, the parts that matter):
    #!/bin/sh
    UE_MODEL=$(/bin/busybox ps | /bin/busybox grep ueventd | /bin/busybox sed 's/\s\s*/ /g' | /bin/busybox cut -d' ' -f2)
    ANDROID_ENV=$(cat /proc/${UE_MODEL}/environ | grep -z ANDROID_PROPERTY_WORKSPACE | cut -d = -f 2)
    EXECUTABLE=$(/bin/basename $(/bin/readlink /proc/$3/exe))
    /bin/log -p e "Crash occurred. Executable: $EXECUTABLE, PID: $3"
    CORE_DIR=$1
    if /bin/exists ${CORE_DIR}; then
        ...dumpstate... ; gzip > ${CORE_DIR}/${CORE_FILE}
    elif /bin/exists /system/chrome/bin/live_crash_reporter; then
        /bin/logwrapper /system/chrome/bin/live_crash_reporter \
          --bin-dir=/system/chrome --home-dir=/data/chrome --pid=$3 \
          --minidump-dir=/tmp --metrics-dir=/data/share/chrome/metrics
    fi

/sbin/coredump_wrapper.sh (a second script present on the device):
    # core dump will be generated in /data/coredump/ if the directory exists and writable.
    /bin/sh /sbin/coredump.sh ${CORE_DIR} ${EXECUTABLE} ${PID} ${HOSTNAME} ${SIGNAL} ${TIME}
    # gWifi core dump handler. Emits DBus signal
    /bin/sh /sbin/gwifi_coredump.sh ${EXECUTABLE} ${PID} ${HOSTNAME} ${SIGNAL} ${TIME}
    # Note: only one of the programs defined here can read the core dump data from stdin.

OBSERVED FACTS (all measured on the device):
1. A process that dies with SIGSEGV causes live_crash_reporter to RUN: its rate-limit counter file increments (0 -> 1) and its minidump directory mtime advances, ~44 s after the crash.
2. But NO minidump file is ever produced, and a wrapper program that live_crash_reporter would launch is never invoked.
3. When live_crash_reporter is run by hand (under emulation) with EMPTY stdin, it prints:
     live_crash_connection.cc(315) Unexpected end of file, size is 0
     live_crash_connection.cc(90)  Could not read the ELF header
     crashpad_handler.cc(75)       Failed to read the core file for binary: , pid: N
   and exits without doing its later work.
4. The crashing processes are Chromium renderer processes in their own PID namespace, so /proc/<pid> as seen by the helper may not resolve.

QUESTIONS — answer each concretely, citing shell/kernel behaviour:

1. In the pipe form of core_pattern, how exactly does the kernel pass the core image to the helper: which file descriptor, and what happens to that fd if the helper is `/bin/sh script.sh ...` and the script runs OTHER pipeline commands (like the `ps | grep | sed | cut` line above) BEFORE reading stdin? Can a shell pipeline in the script consume or discard the core stream?

2. In `/bin/sh` (this device uses busybox ash), when the script itself is the interpreter for a piped command, is stdin of the script the core image, and does a pipeline inside the script (`cmd1 | cmd2 | cmd3`) redirect the script's own stdin? Is the script's stdin still the core image after such a pipeline has run?

3. Given fact 1 (the helper runs and increments its counter) but fact 2 (no minidump, no downstream program), what are the plausible reasons the core image arrives EMPTY (size 0)? Rank them with reasoning. Consider specifically: RLIMIT_CORE=0 in the crashing process, the kernel writing to the pipe after the helper already read/closed it, the helper being invoked through /bin/logwrapper (which may consume stdin), and the crashing task being reaped before the pipe is filled.

4. Does the presence of /bin/logwrapper in the invocation change stdin handling? What does logwrapper typically do with the child's stdin?

5. Practical check the operator can do WITHOUT the device: is there any way, from the scripts alone, to determine whether the empty-stdin is caused by logwrapper vs RLIMIT_CORE=0 vs the shell pipeline? Suggest 2-3 concrete diagnostics.

Write the report to results.md, under 800 words, structured under these question headings. Do not use any network device. Mark speculation clearly.
