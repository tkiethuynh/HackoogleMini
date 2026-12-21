# CDP :9222 enablement on Peter (cast_shell 92.0.4515.0)

## Confirmed binary facts (file offsets; vaddr = file+0x10000 in .data.rel.ro)
- `RemoteDebuggingServer::UpdateServer` @ `0xdfb67c`:
  - starts `:9222` only if `byte[this+24] != 0` **and** `observers_.size()` (`[this+16]`) > 0.
  - `byte[this+25]` is `is_started_`; if either condition fails and `is_started_` is set, it calls
    `StopIfNeeded` @ `0xdfb628` (logs "Stopping Devtools server.").
- `StartIfNeeded` @ `0xdfb5dc` (logs "Devtools started"); `StopIfNeeded` @ `0xdfb628`.
- `EnableWebContentsForDebugging` @ `0xdfb69a` (inserts observer, then `UpdateServer`).
- `DisableWebContentsForDebugging` @ `0xdfb724` (erases observer, then `UpdateServer`).
- `SetEnabledForRemoteDebugging(true)` @ `0xdfb73c` (`strb #1,[this+24]`), false @ `0xdfb5b0`
  (`strb #0,[this+24]`).
- `RemoteDebuggingServer` ctor @ `0xdfb4b8` (called from `0xdee388`, allocates 36 bytes) resets
  `byte[+24]=0` and `byte[+25]=0` at boot and reads `--remote-debugging-port` (default 9222).
  So after every reboot `enabled_for_dev_` is 0 until something calls `0xdfb73c`.

## The 6-method interface at vtable file offset 0x3c37d9c (vaddr 0x3c47d9c)
- Entries: `0xdf9a61` (D1), `0xdf9ae7` (D0), then 6 virtual methods:
  - m0 `0xdf9ba9` (`0xdf9ba8`) - logs "Immediately deleting CastWebView for " / "Deleting CastWebView for "
    (strings from `cast_web_service.cc`; likely OwnerDestroyed/CreateWebView path)
  - m1 `0xdf9ed1` (`0xdf9ed0`)
  - m2 `0xdf9e29` (`0xdf9e28`)
  - m3 `0xdf9e5d` (`0xdf9e5c`)
  - m4 `0xdf9ebd` (`0xdf9ebc`): `ldr r0,[r0,#12]; cbz r0; b.w 0xdfb73c`  => **sets byte[+24]=1**
  - m5 `0xdf9ec7` (`0xdf9ec6`): `ldr r0,[r0,#12]; cbz r0; b.w 0xdfb5b0`  => clears byte[+24]=0
- Therefore the object at this vtable has a `RemoteDebuggingServer*` at offset 12; m4/m5 are the
  only callers of `0xdfb73c`/`0xdfb5b0` in the binary (verified by branch scan).
- The interface name string `chromecast.mojom.CastWebService` is at `0x58217e` (GOT `0x3e77c80`);
  `chromecast.mojom.CastWebContents` is at `0x58215d` (GOT `0x3e77f5c`). The vtable's m0 is in
  `cast_web_service.cc`, so this is most likely the CastWebService/CastWebContents Mojo
  implementation; exact mojom method names still need confirmation from the generated stub
  (m4/m5 are effectively Enable/DisableRemoteDebugging).
- `CastWebContentsImpl::SetEnabledForRemoteDebugging(bool)` @ `0xdf771c` (vtable slot `0x3c37b3c`)
  reads `params_->enabled_for_dev` at `[params+0xa0]`, calls `0xdfb69a`/`0xdfb724` with
  `web_contents_=[this+0x98]` and `remote_debugging_server_=[this+0xbc]`, then propagates to
  `inner_contents_` (`[this+0xdc]`). Its ctor calls `0xdfb69a` when `enabled_for_dev` is true.

## Why 9222 was open before reboot and closed now
- `enabled_for_dev` in CastWebContents only adds an observer (`0xdfb69a`). `UpdateServer` still
  requires `RemoteDebuggingServer::byte[+24]=1`, which only m4 (`0xdfb73c`) sets.
- After reboot the ctor resets byte[+24]=0. Unless the Cast runtime (or a Mojo caller) invokes m4
  again, `UpdateServer` stops/never starts :9222 even when the receiver app is loaded.
- Public 92 `RuntimeApplicationBase`/`CastWebContentsImpl` only pass `enabled_for_dev`; the
  internal cast_core in this build likely calls the 6-method interface's m4 on app launch when
  the app config enables dev mode. That call is what was lost on reboot (or the app config
  changed). `enabled-for-dev=true` in the platform store is not sufficient by itself.

## Can receiver JS invoke m4?
- Not directly today: `window.Mojo` is undefined and `window.chrome` has no enumerable keys.
  `cast.__platform__.channel` is a Cast V2 message channel, not a generic Mojo binder.
- If Mojo JS bindings are enabled for the page (e.g. Cast app config `enable_webui_bindings_permission`
  / `MojoJS` feature, or `--enable-blink-features=MojoJS`), JS could do
  `Mojo.bindInterface('chromecast.mojom.CastWebService', ...)` and send m4 (ordinal 4) to set
  byte[+24]=1. Without bindings, no direct JS path is known.
- `cast.__platform__.PortConnector`/`metrics`/`accessibility` do not expose this interface.

## Actionable next steps
1. Check Peter now: `curl http://192.168.9.96:9222/json` and `/setup/eureka_info`; if closed,
   STOP+LAUNCH BA43060D via Cast V2 and watch for "Enabling dev console for CastWebContentsImpl"
   (`0x15423e`) and "Devtools started" (`0x1f79ca`) in cast_shell logs.
2. Via MITM `clients3.google.com` `baseconfig_mod.bin` (and/or `/fakeapp.conf` if writable),
   add dev-mode feature for app BA43060D: `cast_core_renderer_features` -> `enable_dev_mode`
   (106 source: `RuntimeApplicationBase::GetEnabledForDev()` reads
   `feature::kCastCoreRendererFeatures` -> `feature::kEnableDevMode`). Also try
   `enable_webui_bindings_permission=true` so the page gets Mojo bindings.
3. Relaunch the receiver app (or reboot) and re-check :9222. If the runtime calls m4 on launch,
   port 9222 opens; if only `0xdfb69a` runs, byte[+24] stays 0 and :9222 stays closed.
4. If config alone does not call m4, use the receiver page with Mojo JS bindings to bind
   `chromecast.mojom.CastWebService` and invoke method 4 (or find the Cast V2 message that makes
   cast_core call it). Confirm the exact mojom interface/method names from the generated stub
   around `0xdeb940` / `0xdded00` before relying on the ordinal.
