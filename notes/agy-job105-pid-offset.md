# Feasibility Report: PID Namespace Offset Manipulation & Process Creation Under Seccomp

## Summary

From inside a seccomp-sandboxed 32-bit Chromium renderer page on ARM Linux 3.8 with the observed `clone` behavior, **neither objective is possible using allowed syscalls**:

1. **You cannot change the difference between the page's inner PID and outer PID** (`outer_pid - inner_pid`).
2. **You cannot create a separate process that stays alive independently** of the page.

---

## 1. Observed `clone` Policy Breakdown

From Linux kernel UAPI headers (`/usr/include/linux/sched.h` and `/usr/include/asm-generic/signal.h`), the tested `clone(flags, ...)` values map to:

| `flags` | Bitmask Breakdown | Observed Result | Meaning |
| :--- | :--- | :--- | :--- |
| `0x3d0f00` | `CLONE_VM` (`0x100`) \| `CLONE_FS` (`0x200`) \| `CLONE_FILES` (`0x400`) \| `CLONE_SIGHAND` (`0x800`) \| `CLONE_THREAD` (`0x10000`) \| `CLONE_SYSVSEM` (`0x40000`) \| `CLONE_SETTLS` (`0x80000`) \| `CLONE_PARENT_SETTID` (`0x100000`) \| `CLONE_CHILD_CLEARTID` (`0x200000`) | **Allowed** | Standard `pthread_create` thread creation within the same thread group. |
| `17` (`0x11`) | `SIGCHLD` (`17`) | **`-1 EPERM`** | Standard `fork`-style child process creation; explicitly rejected with `EPERM`. |
| `0x100` | `CLONE_VM` (`0x100`) | **Aborts page** | Non-thread `clone` flag combination rejected with `SIGSYS` by the seccomp filter. |
| `0x111` | `CLONE_VM` (`0x100`) \| `SIGCHLD` (`17`) | **Aborts page** | Non-thread `clone` flag combination rejected with `SIGSYS` by the seccomp filter. |

This behavior indicates a Chromium seccomp-bpf `clone` policy that permits only thread creation (`CLONE_THREAD` with the `0x3d0f00` mask), returns `EPERM` for `SIGCHLD` (`fork`), and terminates the process (`SIGSYS`) on any other `clone` flags.

---

## 2. Why the Inner/Outer PID Difference Cannot Be Changed

1. **A live process's PIDs are immutable:**
   When the page process was created inside its PID namespace, the kernel assigned a `struct pid` containing one numeric ID per namespace level (both the inner namespace PID and the outer/ancestor namespace PID). Linux provides no syscall to modify the PID or thread-group ID (`tgid` / `getpid()`) of an already-running process in either namespace.

2. **`clone(0x3d0f00)` cannot shift the inner/outer offset:**
   - Creating a thread with `clone(0x3d0f00)` does not alter the page's process ID (`getpid()`) in either namespace.
   - For the newly created thread's own thread ID (`gettid()`), the kernel's PID allocator assigns a new ID simultaneously across **every** ancestor PID namespace level (both inner and outer) for that single `struct pid`. Each thread created by the page increments both the inner TID and the outer TID by 1, keeping `outer_tid - inner_tid` constant unless external processes in the outer namespace happen to allocate outer PIDs concurrently (which the sandboxed page cannot deterministically cause via allowed syscalls) or a namespace wraps at `pid_max` (which jumps by `~pid_max`, not "a few numbers", and is typically blocked by memory/thread limits on 32-bit ARM).

3. **PID namespace creation/manipulation is blocked:**
   Flags such as `CLONE_NEWPID` (`0x20000000`) in `clone` abort the page under seccomp, and `unshare` / `setns` are similarly disallowed by the renderer seccomp filter (and `unshare(CLONE_NEWPID)` would still require spawning a new non-thread child process to take effect).

---

## 3. Why a Separate Persistent Process Cannot Be Created

1. **`clone(0x3d0f00)` creates a thread, not a process:**
   Because `0x3d0f00` sets `CLONE_THREAD`, `CLONE_SIGHAND`, and `CLONE_VM`, the new execution context belongs to the **same process** (same `tgid`, virtual memory `mm`, file descriptor table, signal handlers, and seccomp filter).
   - Even if the main thread exits alone via single-thread `exit` (rather than `exit_group`), the sibling thread remains inside the **same** `tgid`.
   - Any process-wide teardown (`exit_group`, `SIGKILL`, `SIGTERM`, `SIGSYS`, `SIGSEGV`) terminates all threads in the thread group together.

2. **All separate-process syscalls are blocked on 32-bit ARM:**
   - `clone` without the whitelisted thread flags either returns `EPERM` (`17`) or aborts the page (`0x100`, `0x111`, etc.).
   - Dedicated process syscalls (`fork`, `vfork`, `execve`) are likewise blocked by Chromium's renderer seccomp policy.
   - On a native 32-bit ARM Linux 3.8 kernel, there are no other process-creation syscalls and no 64-bit/compat ABI syscall-number mismatch to bypass the filter.
