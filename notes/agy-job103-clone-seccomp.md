# Analysis: `clone()` Behavior in 32-bit Chromium 92 on ARM Linux 3.8

## Flag Breakdown

| Flags | Hex | Symbolic Meaning | Outcome in Chromium 92 Renderer |
| --- | --- | --- | --- |
| `0x3d0f00` | `0x3d0f00` | `CLONE_VM \| CLONE_FS \| CLONE_FILES \| CLONE_SIGHAND \| CLONE_THREAD \| CLONE_SYSVSEM \| CLONE_SETTLS \| CLONE_PARENT_SETTID \| CLONE_CHILD_CLEARTID` | **Allowed** (`kGlibcPthreadFlags` used by glibc `pthread_create`) |
| `17` | `0x11` | `SIGCHLD` (plain `fork()` flags) | **Does not crash** (seccomp returns `-EPERM`, or forks if unsandboxed) |
| `0x100` | `0x100` | `CLONE_VM` | **Renderer process vanishes** (`SIGSYS` via `CrashSIGSYSClone()`) |
| `0x111` | `0x111` | `CLONE_VM \| SIGCHLD` | **Renderer process vanishes** (`SIGSYS` via `CrashSIGSYSClone()`) |

## Why the Page Process Vanishes

The renderer ("page") process runs under Chromium 92's Linux seccomp-BPF sandbox (`BaselinePolicy` in `sandbox/linux/seccomp-bpf-helpers/baseline_policy.cc`), which routes `__NR_clone` (`120` on 32-bit ARM EABI) to `RestrictCloneToThreadsAndEPERMFork()` in `sandbox/linux/seccomp-bpf-helpers/syscall_parameters_restrictions.cc`.

`RestrictCloneToThreadsAndEPERMFork()` evaluates `clone` flags in three branches:

1. **Allowed thread creation (`Allow()`):** Exact matches to expected thread masks—on glibc Linux, `0x3d0f00` (`kGlibcPthreadFlags`). Calls with `0x3d0f00` enter the kernel normally and create a thread.
2. **Cleanly denied forks (`Error(EPERM)`):** Calls where `(flags & (CLONE_VM | CLONE_THREAD)) == 0` (such as `17` / `SIGCHLD`), as well as `CLONE_VM | CLONE_VFORK | SIGCHLD` (`0x4111`). Seccomp returns `-1` with `errno = EPERM` without executing the syscall or killing the renderer process.
3. **Trap and crash (`CrashSIGSYSClone()`):** Everything else falls through to `CrashSIGSYSClone()`, which triggers a `SIGSYS` handler (`SIGSYSCloneFailure`) and immediately aborts the renderer process.

Both `0x100` (`CLONE_VM`) and `0x111` (`CLONE_VM | SIGCHLD`) have `CLONE_VM` (`0x100`) set—so `(flags & (CLONE_VM | CLONE_THREAD)) != 0`—while omitting the remaining thread flags required to match `0x3d0f00` (and lacking `CLONE_VFORK` to match `0x4111`). As a result, seccomp traps the `clone()` syscall **before the kernel creates any child**, terminating the renderer process immediately even if the child function only loops.

*(Note: Mainline Linux 3.8 did not yet enable `HAVE_ARCH_SECCOMP_FILTER` on 32-bit ARM, so this behavior indicates a 3.8 ARM kernel with seccomp-BPF backported, as used on ChromeOS/Cast/embedded targets. Without seccomp-BPF, the Linux kernel allows `CLONE_VM` without `CLONE_THREAD` and a looping child on its own stack would not terminate the parent.)*

## One Simple Test

In the existing `flags = 17` (`SIGCHLD`) test case, log the return value and `errno` of `clone()`:

```c
errno = 0;
long ret = clone(child_fn, child_stack_top, 17 /* SIGCHLD */, NULL);
// Print or inspect: ret and errno
```

- **If `ret == -1` and `errno == EPERM` (`1`):** Seccomp-BPF (`RestrictCloneToThreadsAndEPERMFork()`) is active—confirming that `17` only "worked" in the sense of surviving without a crash (`Error(EPERM)`), `0x3d0f00` is the whitelisted `pthread_create` mask (`Allow()`), and `0x100` / `0x111` are killed synchronously by `CrashSIGSYSClone()` (`SIGSYS`).
- **If `ret > 0`:** Seccomp-BPF is not active on this kernel/build, and the failure with `0x100` / `0x111` occurs after `clone()` returns rather than inside the seccomp filter.
