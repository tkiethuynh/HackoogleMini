# Process Confinement Design Reference Note

## 1. Dynamic Loader Startup and Denied Syscalls

When `execveat` starts a dynamically linked ELF binary, the kernel parses `PT_INTERP`, maps both the executable and dynamic linker (`ld.so` / `ld-linux`), and transfers execution to `ld.so`. Before `main()` runs, `ld.so` resolves `DT_NEEDED` shared libraries (including `libc.so`):

- **`openat` (and `open`):** Required. `ld.so` calls `openat` to open `/etc/ld.so.cache`, optional `/etc/ld.so.preload`, and each `.so` across search paths (`RPATH`/`RUNPATH`, `LD_LIBRARY_PATH`, default directories) to obtain file descriptors for `mmap`. When `openat` and `open` return `EPERM`, `ld.so` cannot load `libc.so` and aborts immediately.
- **`access`:** Used by `ld.so` to probe optional control files (e.g., `/etc/ld.so.nohwcap`). `EPERM` on optional probes can be tolerated, unlike `openat`.
- **`readlink`:** Used for `$ORIGIN` expansion or `/proc/self/exe` resolution; `EPERM` breaks `$ORIGIN`-relative library lookup.

Only a statically linked binary with no external shared-library dependencies can start under this filter.

## 2. Effect of `no_new_privs` on Set-User-ID and File Capabilities

Setting `PR_SET_NO_NEW_PRIVS` sets a permanent per-task bit (`PFA_NO_NEW_PRIVS` in `task->atomic_flags`, checked via `task_no_new_privs(current)`). It cannot be cleared and is inherited across `clone`/`fork` and `execve`/`execveat`.

During `execveat` credential setup (`bprm_fill_uid` and `cap_bprm_creds_from_file` in `fs/exec.c` and `security/commoncap.c`):

- **Set-user-ID / set-group-ID bits (`S_ISUID` / `S_ISGID`):** The kernel ignores these mode bits, keeping the caller's existing effective UID/GID.
- **File capability bits (`security.capability` xattr):** The kernel blocks privilege elevation from file capabilities (`fP`/`fE`), bounding the resulting capability sets to what the task already held.

In seccomp design, `no_new_privs` is required for unprivileged filter installation so a confined parent cannot cause a privileged binary to misbehave via injected `EPERM` failures.

## 3. Seccomp Filter Inheritance Across `execveat`

Yes, a seccomp filter is inherited across `execveat`.

In the Linux kernel, seccomp state is attached to the thread control block (`struct task_struct`, via `task->seccomp.mode` and `task->seccomp.filter`), **not** to the virtual memory descriptor (`struct mm_struct`). Each `struct seccomp_filter` holds a reference-counted BPF program and a `prev` pointer forming an immutable filter chain evaluated newest-to-oldest.

Because `execveat` replaces the task's `mm_struct` (unmapping old code/data and mapping the new image) while reusing the same `struct task_struct`, `task->seccomp` persists unmodified. Child tasks and threads created via `clone` copy the `filter` pointer and increment its reference count.

## 4. Operations Impossible vs. Possible Under Full File Ownership

Seccomp-BPF evaluates at syscall entry (`__secure_computing`) **before** VFS, credential, or DAC ownership checks. Therefore, full administrative file ownership—or even UID 0—cannot override `EPERM` returned by the filter.

Assuming the filter enforces the stated allow/deny behavior:

- **Impossible (blocked with `EPERM`):**
  - Opening or inspecting files by path (`open`, `openat`, `access`, `readlink`).
  - Modifying filesystem namespaces or metadata (`mkdirat`, `unlinkat`, `renameat`, `symlinkat`, `linkat`, `chmod`).
  - Creating or connecting network endpoints (`socket`, `connect`).
  - Querying or altering resource limits (`prlimit64`, `setrlimit`).
  - Launching dynamically linked executables (blocked during `ld.so` startup) or opening new executables by path.
- **Possible (permitted by filter, subject to normal kernel checks):**
  - Writing to already-open file descriptors (`write`, e.g., inherited pipes or stdout/stderr).
  - Managing anonymous or pre-opened fd virtual memory (`mmap`, `mprotect`).
  - Executing an already-open statically linked file descriptor (`execveat` with `AT_EMPTY_PATH`).
  - Creating threads/tasks matching the allowed `clone` flag set.
  - Sending signals (`kill`, constrained only by UID/credential rules), process control (`prctl`), synchronization, sleeping, and PID lookup (`futex`, `nanosleep`, `getpid`).

## 5. Cross-Process Memory Observation and Modification Mechanisms

Linux provides several mechanisms to inspect or modify another process's address space:

1. **`ptrace` (`PTRACE_PEEKDATA`, `PTRACE_POKEDATA`, `PTRACE_ATTACH`/`SEIZE`):** Syscall-based debugging attachment and memory access.
2. **`process_vm_readv` / `process_vm_writev`:** Direct cross-process memory copy syscalls.
3. **`/proc/<pid>/mem`:** Opening the procfs memory pseudo-file (`open`/`openat`) followed by `read`/`pread64` or `write`/`pwrite64`.
4. **Shared memory mappings (`mmap` with `MAP_SHARED`):** Mapping a file descriptor (e.g., `memfd`, POSIX/SysV shm, or regular file) concurrently mapped by another process.

Under the described filter:

- `ptrace`, `process_vm_readv`, and `process_vm_writev` are **not** in the permitted syscall set and cannot be used.
- `/proc/<pid>/mem` cannot be opened because `open` and `openat` return `EPERM` (and `read`/`pread64` are also unpermitted).
- **`mmap` is permitted:** if the confined process already holds an inherited file descriptor shared with another process prior to confinement, it can map that descriptor with `MAP_SHARED` and observe or modify the shared pages directly in user space without additional syscalls.
