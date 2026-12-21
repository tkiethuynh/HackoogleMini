# Triggering CDP :9222 on Peter (fw 3.78.540761, cast_shell Chrome 92)

## Confirmed caller (matches agy job90)
- `ChromecastService::OnConnectivityChanged(bool)` at `0x1d227c8`; method-name string
  `OnConnectivityChanged` @ `0x208491`, source path `.../internal/service/chromecast_service.cc`
  @ `0x25069a`.
- At `0x1d227f2` it selects a CastWebService proxy vtable slot: connected -> offset 24
  (slot 6 = `EnableRemoteDebugging`), disconnected -> offset 28 (slot 7 =
  `DisableRemoteDebugging`).
- Stub vtable @ file `0x3c37d9c`: slot 6 = `0xdf9ebd` -> `0xdfb73c` (sets
  `byte[this+24]=1`, calls `UpdateServer`); slot 7 = `0xdf9ec7` -> `0xdfb5b0` (sets
  `byte[this+24]=0`, calls `UpdateServer`).
- `RemoteDebuggingServer::UpdateServer` @ `0xdfb67c` starts 9222 (`0xdfb5dc`) only if
  `byte[this+24]!=0` AND `[this+16]` (`observers_.size()`) > 0; otherwise stops it
  (`0xdfb628`). `EnableWebContentsForDebugging` @ `0xdfb724` adds the observer and calls
  `UpdateServer`.
- Interface strings in binary: `chromecast.mojom.CastWebService` @ `0x58217e`,
  service `cast_browser` @ `0x582443`; interface-name pointer table @ `0x3e67c80`.

## Boot/baseconfig evidence
- `mido:~/mitm/mitm.log` lines 43226-43227: at `03:48:00` (reboot) MITM served
  `baseconfig_mod` 641757 bytes. Hash matches `work/baseconfig_mod2.bin`
  (`sha256 93a3d501...`), so the boot-time override was active.
- `baseconfig_mod2.bin` = device baseconfig + one extra protobuf field-2 app entry
  `BA43060D` ("Hackoogle Receiver", URL `https://cast.001060.127/receiver.html`).
  Top-level protobuf field 4 is varint `0xBA43060D` (3124954637) in both device and mod.
- No `enabled_for_dev` / `dev_mode` in baseconfig JSON or the BA43060D app protobuf.
  The platform store `enabled-for-dev` is nevertheless `true`: `cast-srv/access.log`
  lines 8381, 8485, ... show `cast.__platform__.queryableData` key `enabled-for-dev`
  value `true`; key string @ `0x5d70ab`, queryableData builder @ `0x1de9fd8` reads
  `byte[obj+0x41]` (`enabled_for_dev_`). So the receiver web contents is in `observers_`.
- `process.json` has `--app-config-path=/fakeapp.conf`, no `--enable-debug`. Note the
  `RemoteDebuggingServer` ctor ignores its `start_immediately` arg in this build, so
  `EnableRemoteDebuggingImmediately()`/`--enable-debug` would not start 9222 anyway.
- `cast-srv/access.log`: receiver.html reloads at 03:45:52, 03:46:58, 03:48:06/17/46,
  etc. App launch/background reload alone did not open 9222.

## Additional trigger paths / caveats
1. **Connectivity false->true transition is the practical trigger.** Fail
   `connectivitycheck.gstatic.com/generate_204` (and `clients1.google.com`) with HTTP 500
   for 4 checks (~40 s at 10 s interval), then restore 204. This drives
   `ConnectivityCheckerImpl::SetConnected(false)` then `(true)` ->
   `OnConnectivityChanged(true)` -> `EnableRemoteDebugging`. Proven on-device.
2. **Time-sync gate.** `SetConnected(true)` requires network connected AND time synced.
   If time sync is pending, completing it after the receiver app is up can also produce
   the true transition. If the checker initializes already-connected without a
   `SetConnected(true)` edge, no `EnableRemoteDebugging` fires after reboot -- this is
   the likely reason STOP+LAUNCH alone failed.
3. **Ordering matters.** If `EnableRemoteDebugging` fires while `observers_` is empty,
   `byte[this+24]` stays 1 and a later app launch (observer add @ `0xdfb724`) will start
   9222. Conversely, if the transition happened before ChromecastService was listening,
   nothing sets the flag; a fresh false->true edge is required.
4. **Avoid flaps after opening CDP.** `OnConnectivityChanged(false)` calls
   `DisableRemoteDebugging` (`0xdfb5b0`), clearing `byte[this+24]` and stopping 9222;
   destroying the receiver web contents also removes the observer and stops 9222.
5. **Cast V2 LAUNCH/STOP does not call EnableRemoteDebugging.** It only creates/destroys
   the observer. No Cast V2 message or launch parameter was found that calls ordinal 4.
6. **baseconfig edit is optional.** `enabled_for_dev` is already true at runtime; if
   editing `~/mitm/baseconfig_mod.bin`, keep field-4 varint `0xBA43060D` and the
   BA43060D app entry, and keep the file at 641757 bytes (served only for
   `clients3.google.com` baseconfig requests).
