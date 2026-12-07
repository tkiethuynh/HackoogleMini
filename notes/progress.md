# Task 2 Progress Log

Summary of advancements completed on 2026-12-07 while physical device and firmware binary routes remain blocked on this remote host (see [notes/blockers.md](blockers.md)).

## 1. Documentation & Workspace Reconciliation
- Reconciled [notes/findings.md](findings.md), [notes/ondevice-plan.md](ondevice-plan.md), and [notes/agent-status.md](agent-status.md) with verified evidence and public release records (see [notes/recheck.md](recheck.md)).
- Synced post-provisioning observations (`F19`–`F27`) from `googlehomemini/notes/findings.md` into `notes/findings.md` with explicit evidence-gap notes.
- Corrected the Magellan (`CVE-2018-20346`) and `3.75.468362` / `3.78.540761` timeline errors, certificate serial (`L39IRU`), JSON field names (`multi_user_supported`), and `scripts/nand-decode.py` scope description.

## 2. Track A Local LLM + MCP Agent Fixes (`reconstruction/agent/`)
Fixed verified runtime bugs in both `reconstruction/agent/` and `googlehomemini/reconstruction/agent/`:
- [mcp_pool.py](../reconstruction/agent/mcp_pool.py): Fixed `stdio_client(params)` context handling to properly enter `(read, write)` and `ClientSession(read, write)` via `AsyncExitStack`, added `close()` lifecycle cleanup, and allowed injecting server configs for testing.
- [llm.py](../reconstruction/agent/llm.py): Added `<think>...</think>` stripping for reasoning models (`deepseek-r1`), JSON-string tool argument parsing, and normalized `tool_calls` dict serialization.
- [tts.py](../reconstruction/agent/tts.py): Added `_model_sample_rate()` reading Piper `<model>.onnx.json` sidecar metadata instead of hardcoding a rate contradicting the comment, and enabled `allow_reuse_address` on the HTTP server.
- [voice_loop.py](../reconstruction/agent/voice_loop.py): Fixed minimum utterance byte threshold (`(MIC_SAMPLE_RATE * 2) // 4` for `int16`) and replaced blocking `audio_q.put()` inside the PortAudio callback with non-blocking `put_nowait()` overflow handling.
- [main.py](../reconstruction/agent/main.py) & [pi_whisper_server.py](../reconstruction/agent/pi_whisper_server.py): Ensured `await pool.close()` runs on shutdown.

## 3. Script & Test Coverage (`scripts/` and `tests/`)
- Fixed `--host <ip>` CLI parsing in [scripts/get-build-info.sh](../scripts/get-build-info.sh) (mirrored in `googlehomemini/scripts/get-build-info.sh`).
- Added unit tests in [tests/test_agent.py](../tests/test_agent.py) and [tests/test_tooling.py](../tests/test_tooling.py) covering `MCPPool`, `llm.respond`, `tts` WAV/HTTP delivery, `voice_loop` VAD & callback overflow, `scripts/nand-decode.py`, and `scripts/decode_gatt.py`.
- Verification run (`python3 -m unittest discover -s tests -v`): **8/8 tests passed**.

## 4. Live Tunnel Identification & Probing (2026-12-07)
- **Reachability unblocked:** Documented the active SSH tunnel (`18008/18443/18009` → `192.168.9.95` `Pineapple`; `28008/28443/28009` → `192.168.9.96` `Peter`, via `tkiethuynh@100.84.120.27`) and remaining one-way callback constraints in [notes/blockers.md](blockers.md).
- **Target identification (`F28`):** Archived `8008` and `8443` `eureka_info` captures under `notes/evidence/` for both units; proved **both** `Pineapple` (`GB`, 2.4 GHz) and `Peter` (`US`, 5 GHz) are Gen 1 `H0A` (`mushroom`) running `3.78.540761` (designating `Pineapple` as primary target and `Peter` as spare).
- **Live surface mapping (`F29`–`F31`):** Mapped HTTP `:8008` vs HTTPS `:8443` auth boundaries (`401` `Cast-Local-Authorization-Token` vs unauthenticated `eureka_info` and `POST /setup/assistant/check_ready_status`), dual TLS identities (`8443` factory cert vs `8009` ephemeral 48h cert + `tp.deviceauth`), and Cast V2 `RECEIVER_STATUS` / `GET_APP_AVAILABILITY`.
- **Tooling updates:** Updated [scripts/setup_api.py](../scripts/setup_api.py) and [scripts/get-build-info.sh](../scripts/get-build-info.sh) (mirrored in `googlehomemini/scripts/`) to support tunneled ports (`--port`, `--http-port`, `--https`/`--http`).
