# Port 9222 Remote Debugging Analysis

## 1. What Called `CastWebService::EnableRemoteDebugging`
- Upstream Chromium 92/106 (`/tmp/chromecast92`, `/tmp/cc106`) lacks `CastWebService::EnableRemoteDebugging`; upstream starts DevTools via `EnableRemoteDebuggingImmediately()` (`true`) and `CastWebContentsImpl::SetEnabledForRemoteDebugging()`.
- In this firmware's Cast browser binary, `RemoteDebuggingServer::RemoteDebuggingServer` (`0xdfb4b8` -> `0xdfb560`) initializes both `byte[this+24]` (`enabled_`) and `byte[this+25]` (`is_started_`) to `0` (`0xdfb584`).
- The sole caller of `CastWebService::EnableRemoteDebugging` (vtable slot `+24`, ordinal 4, `0xdf9ebc` -> `0xdfb73c`) and `DisableRemoteDebugging` (slot `+28`, ordinal 5, `0xdf9ec6` -> `0xdfb5b0`) is `ChromecastService::OnConnectivityChanged(bool connected)` at `0x1d227c8` (indirect call at `0x1d227ea..0x1d227fc` via `[[this+0x218]+0x2c]`).
- `ChromecastServiceBase::StartInternal` (`0x1d24c82..0x1d24c9c`) registers `ChromecastService` as a `ConnectivityObserver` and immediately invokes `OnConnectivityChanged(connectivity_checker_->Connected())`.
- `ConnectivityCheckerImpl::SetConnected` (`0x121ba28`) sets `connected_and_time_synced_ = network_connected_ && time_sync_tracker_->IsTimeSynced()`. It transitions to `true` only after:
  1. `HEAD https://connectivitycheck.gstatic.com/generate_204` returns `net::OK` (valid TLS) and HTTP `204` (after going up, periodic checks switch to `http://connectivitycheck.gstatic.com/generate_204`), AND
  2. `TimeSyncTracker::IsTimeSynced()` is `true`.
- Before reboot, connectivity + time sync succeeded, firing `OnConnectivityChanged(true)` -> `EnableRemoteDebugging()`. After reboot, if either check has not succeeded (e.g., blocked by local MITM or unsynced clock), `byte[this+24]` stays `0` and port 9222 remains closed even with `BA43060D` launched.

## 2. Binary Call Sites, `process.json`, and `baseconfig_mod2.bin`
- **Proxy vs. in-process**: `CastWebServiceProxy` (vtable `0x3c4a1f0`, ordinal 4 `0xbf7120`, ordinal 5 `0xc019e6`) is constructed only once (`0x1e95efc`, in `RemotingReceiverHost`), which only calls slot `+8` (`CreateWebView`, `0x1e95c42`). `ChromecastService` invokes `EnableRemoteDebugging`/`DisableRemoteDebugging` directly in-process at `0x1d227ea..0x1d227fc`, gated only by `connected`.
- **`enabled_for_dev` (`observers_.size() > 0`)**: In `activity.cc` (`0x1de20b2..0x1de213c`), `CastWebViewParams.enabled_for_dev` is set when the build check (`[0x1b29af0]->vtable[0x5c]`) is `0`, `--enable-debug` is present, or per-app dev flag `[activity+0xb4]` is nonzero (satisfied for `BA43060D` via `BaseConfiguration` field 4 = `3124954637` = `0xBA43060D`).
- **`dev_mode` / `dev_mode_origin`**: Referenced in `web_application.cc` (`0x1ea408c..0x1ea4118`) and `0x18fd33c..0x18fd3b8` for app/renderer feature config, not `EnableRemoteDebugging`.
- **`process.json` `external_flags`**: Includes `app-config-path`, `config-download-server-url`, `config-app-download-server-url`, `ignore-certificate-errors`, `disable-web-security`, `cast-demo-mode`, `test-mode-app-url`, `vmodule`. Does **not** include `enable-debug`, `remote-debugging-port`, or `connectivity-check-url`.
- **`baseconfig_mod2.bin`**: Top-level JSON fields are `cloud_cast_app`, `cast_receiver_flags`, `preload_config`, `experiments`, and a `9222` port entry (unreferenced by the binary, which defaults to `9222` or `--remote-debugging-port`). No `dev_mode` or `dev_mode_origin` fields exist. `BA43060D` appears in protobuf field 2 (app list) and field 4 (`0xba43060d`).

## 3. Concrete Ways to Trigger `EnableRemoteDebugging`
1. **Satisfy `ConnectivityCheckerImpl` (recommended, no binary/flag change)**:
   - Allow NTP/time sync so `TimeSyncTracker::IsTimeSynced()` becomes `true`, AND allow `HEAD https://connectivitycheck.gstatic.com/generate_204` to return a valid-TLS HTTP `204` (passthrough to Google, or local `204` if `--ignore-certificate-errors` is active via `external_flags`).
   - Once both succeed, `ConnectivityCheckerImpl::SetConnected(true)` triggers `ChromecastService::OnConnectivityChanged(true)` -> `CastWebService::EnableRemoteDebugging()` -> `UpdateServer()`, opening TCP 9222 while `BA43060D` (or any `enabled_for_dev` WebContents) is active.
2. **ExternalConnector Mojo IPC**: Binding `chromecast.mojom.CastWebService` on service `"cast_browser"` and sending empty-payload ordinal `4` directly sets `byte[this+24] = 1`.
3. **Ineffective paths**: Cast V2 `STOP`/`LAUNCH`, launch params, `baseconfig` JSON edits (`dev_mode`/`dev_mode_origin`), `--app-config-path`, and `--enable-debug` do not invoke `EnableRemoteDebugging` or set `byte[this+24]`.
