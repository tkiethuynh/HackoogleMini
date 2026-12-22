# Core Dump Stdin Analysis (`core_pattern` and `live_crash_reporter`)

## 1. Kernel `core_pattern` Pipe Mechanics and Pre-Read Pipelines

When `/proc/sys/kernel/core_pattern` starts with `|`, Linux 3.8.13 `do_coredump()` (`fs/coredump.c`) launches the helper via `call_usermodehelper` with `umh_pipe_setup()`. The kernel creates an anonymous pipe, sets `cprm.file` to the **write end**, and installs the **read end** at **file descriptor 0 (stdin)** of the helper (`/bin/sh`). The crashing task writes the ELF core image synchronously via `binfmt->core_dump()` (`dump_write()`), while `/bin/sh` reads `/sbin/coredump.sh` from a higher fd so fd 0 stays connected to the core pipe.

Running `ps | grep | sed | cut` inside `$(...)` before reading stdin creates new pipes between those stages inside forked child processes. The first command (`ps`) inherits fd 0, and none of `/bin/busybox ps`, `cat /proc/${UE_MODEL}/environ`, `readlink`, `basename`, `/bin/log`, or `/bin/exists` read fd 0. Therefore, they do not consume or discard the core stream. (Only a first-stage command that actually reads fd 0 would drain the shared kernel pipe.)

## 2. BusyBox `ash` Behavior with Pipelines in a Piped Helper

When BusyBox `ash` (`/bin/sh`) runs `/sbin/coredump.sh` as a `core_pattern` helper, **fd 0 of the interpreter is the kernel core pipe**.

A pipeline (`cmd1 | cmd2 | cmd3`, inside or outside `$(...)`) wires pipes only between the forked child processes for those commands. It **does not redirect the parent `ash` process's own fd 0**. Once the pipeline finishes, the script's fd 0 still points to the unread core pipe unless `cmd1` read from fd 0.

## 3. Plausible Causes for Empty (Size 0) Stdin, Ranked

Fact 1 shows `do_coredump()` ran and started the helper (ruling out `PR_SET_DUMPABLE=0`, which aborts before launching the helper). Ranked causes for size-0 stdin reaching `live_crash_reporter`:

1. **Most likely — `/bin/logwrapper` replaces or closes fd 0:** If `/bin/logwrapper` binds the child's fd 0 to `/dev/null` or closes it before launching `live_crash_reporter`, `live_crash_reporter` immediately reads EOF (size 0), matching Fact 3. *(Speculation: exact fd 0 behavior depends on the device's `logwrapper` build; see Question 4.)*
2. **Unlikely — `RLIMIT_CORE=0` in the crashing renderer:** In mainline Linux 3.8.13 `fs/coredump.c`, when `core_pattern` is a pipe (`ispipe`), the kernel skips the `RLIMIT_CORE` minimum-size check and resets `cprm.limit` to `RLIM_INFINITY`. Under stock 3.8.13, `RLIMIT_CORE=0` does not yield a 0-byte piped core. It could do so only if a vendor kernel patch enforces `RLIMIT_CORE=0` inside `dump_write()` *after* spawning the helper. *(Speculation: unverified without inspecting the kernel image.)*
3. **Ruled out — Kernel writes after helper reads/closes fd 0:** Reading an empty pipe while the kernel holds the write end blocks rather than returning EOF. Closing fd 0 early causes `EPIPE` in the kernel write loop, not 0-byte EOF in `live_crash_reporter`, unless a prior step closed or replaced fd 0.
4. **Ruled out — Crashing task reaped before pipe is filled:** `do_coredump()` runs inside the crashing task *before* `do_exit()` makes it reapable, so the dump is written before reaping is possible. PID-namespace mismatch (Fact 4) breaks `/proc/$3/exe` (`readlink` outputs nothing; `basename` fails without touching fd 0) and any `/proc/<pid>` lookup inside `live_crash_reporter`. *(Speculation: the ~44 s delay in Fact 1 likely reflects pre-dump renderer teardown or post-EOF work, since empty stdin fails immediately in Fact 3.)*
5. **Ruled out — BusyBox `ash` pipeline in `coredump.sh`:** None of the pre-branch commands read fd 0 or alter `ash`'s fd 0.

## 4. `/bin/logwrapper` and Stdin Handling

Android-style `logwrapper` allocates a pseudo-terminal (`/dev/ptmx` and `/dev/pts/N`) to capture child stdout/stderr into logs. Depending on the build:
- Some versions redirect fd 0 to `/dev/null` (or close fd 0) so logged services do not read the caller's stream—causing **immediate 0-byte EOF** in `live_crash_reporter`.
- Some attach fd 0, 1, and 2 to the PTY slave without forwarding parent stdin to `/dev/ptmx` (typically blocking on `read(0)` rather than returning immediate EOF).
- Some redirect only fds 1 and 2, leaving fd 0 intact.

## 5. Concrete Diagnostics Without the Device

1. **Test `/bin/logwrapper` under QEMU ARMv7 user-mode:** Run `printf 'ELFtest' | qemu-arm ... /bin/logwrapper /bin/busybox wc -c`. Output `0` confirms `logwrapper` drops stdin; `7` clears it.
2. **Test `/sbin/coredump.sh` under BusyBox `ash`:** Run `printf 'ELFtest' | /bin/sh /sbin/coredump.sh /nonexistent proc 999 host 11 0` with stubbed `/bin/logwrapper` and `live_crash_reporter` (`wc -c`) to verify the `ps | grep | sed | cut` pipeline preserves all 7 bytes on fd 0.
3. **Static inspection of `/bin/logwrapper` and kernel binary:** Disassemble `/bin/logwrapper` for `/dev/null` and `dup2(..., 0)` calls, and inspect `do_coredump` in the extracted kernel image to confirm whether `RLIMIT_CORE` is overridden for pipe targets.
