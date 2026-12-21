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

