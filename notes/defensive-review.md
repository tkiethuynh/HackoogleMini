# Defensive review: Peter Cast stack findings

## Scope and evidence

This review summarizes the existing static analysis and prior lab notes for Peter
(Google Home Mini, firmware `3.78.540761`, Cast shell based on Chrome 92). No device
commands or exploit steps were run while preparing this review. The notes below are
based on findings F55–F59 and the accompanying subagent/agy reports; they have not
been independently revalidated here.

## Confirmed security concerns

1. **Remote debugging lifecycle.** The Cast runtime can enable the remote debugging
   server after a connectivity state transition. Once enabled, the server is exposed
   while a receiver WebContents is registered. This creates a browser debugging
   surface whose availability depends on runtime state rather than an explicit,
   authenticated administrator action.
2. **Crash reporter command construction.** The crash reporter derives a filename
   component from executable metadata and includes it in a shell command passed to
   `popen`. The input is not shell-quoted or safely separated from command syntax.
   This is a command-injection design flaw in a privileged crash path.
3. **Privilege boundary.** Existing notes identify privileged helpers reachable from
   lower-privileged Cast/browser processes. The complete root-access chain was not
   proven in the latest saved session; do not treat root access as achieved.

## Recommended fixes

- Remove shell interpretation from crash reporting. Invoke the helper with an
  argument vector (`execve`/equivalent), or construct the output path only from a
  strict allowlist of safe characters. Reject path separators and shell metacharacters
  before any privileged use.
- Keep remote debugging disabled in production builds. Require an authenticated,
  local administrative action to enable it, bind it to loopback where possible, and
  ensure app launch or network state changes cannot enable it implicitly.
- Add regression tests for hostile executable basenames and for receiver/network
  state transitions. Confirm that no privileged subprocess is spawned from metadata.
- Upgrade the embedded Chromium/Cast components and kernel to supported versions,
  then re-audit the crash and debug paths against the shipped binaries.
- Preserve crash logs and a firmware image for vendor triage. Share the report through
  the device vendor's coordinated vulnerability disclosure channel before publishing
  exploit details.

## Current project status

- Renderer code execution and the crash-reporter input-flow issue are documented in
  the existing WIP notes.
- A verified root shell or root beacon is **not** documented as achieved.
- The last saved session said the device's `/tmp` was effectively full and CDP was up.
  The committed session 3 prompt predates that state and should not be used as a
  device-ready checklist without rechecking the device state through authorized,
  non-invasive means.
- Existing committed handoff: `notes/wip-2026-12-21-session3.md` and
  `notes/wip-2026-12-21-session3-prompt.md`.


---

## Addendum: critical review of the fork's own conclusions (2026-12-22, session 8)

The objective for this work explicitly asked for a critical review of the forked project: the upstream research is trusted, the subsequent AI-authored continuation is not. Having now measured the claims directly on hardware and in local controls, several earlier conclusions in `notes/findings.md` are **wrong** and are corrected here. Downstream readers should trust the F-numbers cited, not the older prose.

### Claims that were wrong (all retracted with evidence)

| earlier claim | reality | evidence |
|---|---|---|
| The minidump basename does not come from `readlink(/proc/<pid>/exe)` (F71) | It **does**. The binary builds the path from separate literals (`/proc` + pid + `/` + `exe`, len 3), which is why a plain `grep "/proc/%d/exe"` missed it. | F77, `notes/agy-job112-lcr-gates.md` |
| `setrlimit`/`getrlimit` probes "caused renderer death (fatal under seccomp)" | They are **EPERM, not fatal**; the renderer survives. | F79 |
| No setuid binaries in the image | Wrong method: `unsquashfs` as non-root strips setuid bits. With preserved modes, `dumpstate` is `-rwsr-x--- root:opc`. | F83 |
| `popen` call site is `0x281d0` | That address calls `feof`. `popen` is reached via the shell-join helper at `0x28180`. | F65/F78, `notes/agy-job113-lcr-dumpstate-argv.md` |
| `kill` is available (implied usable) | `kill` is **SIGSYS-fatal** in the renderer. | F86 |
| The `/proc` race / reaped-TGID theory was the blocker (F72) | Refuted: at pipe-dump time the crashing task's `/proc` entry is fully readable. | F81 |

### The finding that invalidates the main track

The whole later half of the fork's effort assumed that aligning a renderer's inner PID with its outer TGID (`P == G`) would let `live_crash_reporter` run `dumpstate`, whose unescaped `-o <minidump path>` argument would execute a command as root. That assumption is **wrong at the first step**:

- A pending fatal signal during `do_coredump()` makes the kernel start the helper and then write **zero bytes** (mido control: 225,280 bytes normally, **0 bytes** with a competing `SIGKILL`). F82.
- Renderer teardown does exactly that.
- Consequence: the coredump channel is empty for renderer crashes, so `P == G` is irrelevant, and the four recorded alignments bought nothing.

### Claims that were nevertheless sound

- The `dumpstate` argv really is `dumpstate -w crash-request -z -o <minidump path>` passed to `popen` **without quoting** — the injection design is real (F78).
- The boot-time `core_pattern` → `coredump.sh` → `live_crash_reporter` chain is as described (F65).
- `FUTEX_LOCK_PI` is reachable from the renderer (F85), so the PI-futex area is not filtered.

### Structural conclusions the fork never drew

Two facts that close off routes the notes still list as open:

1. **`no_new_privs` makes setuid inert.** An unprivileged task can only install a seccomp filter after `PR_SET_NO_NEW_PRIVS`, and the kernel ignores setuid/setgid/file-capability bits on `execve`/`execveat` when that flag is set. So `/chrome/dumpstate` would never run as root even with a working loader. F84.
2. **Inherited seccomp makes a credential escalation useless on its own.** The filter is on the task, not the address space, and survives `execveat`. With uid 0 but the same filter there is still no `open`, no `socket`, no `ptrace`, no `process_vm_writev` — so no file write, no listener, and no way to hijack an unfiltered root daemon. F84/F86.

### Process criticism

The continuation repeatedly treated a *plausible mechanism* as an *achieved capability*, and iterated on alignment for hours against a channel whose first step was broken. It also asserted seccomp behaviour ("fatal") without distinguishing errno from a dead process, and produced a directory-listing tool that returned stale DOM and silently lied about `/data/chrome` (14 vs 104 entries). Each of those was only caught by independent re-measurement, which is precisely why the objective's instruction not to trust the continuation was correct.
