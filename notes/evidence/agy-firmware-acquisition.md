# Firmware Acquisition Evidence — Google Home Mini (`mushroom` / `joplin-b4`) Build `3.78.540761`

- **Date:** 2026-12-07
- **Target Device:** Google Home Mini 1st gen (`Peter`, `192.168.9.96`, tunneled at `127.0.0.1:28008/28443/28009`)
  - `product_name`: `mushroom`, `model_name`: `Google Home Mini`, HW `H0A` (Marvell Armada 1500 Mini Plus `88DE3006`, dual Cortex-A7 ARMv7 LE)
  - Target build: **`3.78.540761`** (`system_build_number: "540761"`, `release_track: "stable-channel"`, `Chrome/92.0.4515.0`)
- **Result:** **FOUND (Exact build `3.78.540761` official full OTA `.zip` acquired and verified against Google's signed Omaha manifest)**

---

## 1. Acquired Firmware Artifact

| Field | Value |
| --- | --- |
| Local path | `target/fw-3.78.540761.zip` |
| Upstream filename | `ota.540761.tz_stable-channel.joplin-b4.306c410f30d96e6fdc4aa221a027510d17adf9ef.zip` |
| Source Omaha endpoint | `POST https://tools.google.com/service/update2` (`appid={6117439b-1508-4065-9e69-2a006d8f7730}`, `board=joplin-b4`, `track=stable-channel`) |
| Source CDN URL | `https://redirector.gvt1.com/edgedl/googletv-eureka/stable-channel/ota.540761.tz_stable-channel.joplin-b4.306c410f30d96e6fdc4aa221a027510d17adf9ef.zip` |
| File size | `95,990,069` bytes (91.54 MiB) — matches Omaha `size="95990069"` |
| SHA-256 | `79180a0312bc8e583d5120894a80c20ffef046b83c5a7731d0d960da70572d32` — matches Omaha `hash_sha256` |
| Reproducible fetch script | `scripts/fetch-fw-378.sh` |

### Exact Omaha Request & Response

Request (`POST https://tools.google.com/service/update2`, `Content-Type: text/xml`):
```xml
<?xml version="1.0" encoding="UTF-8"?>
<o:gupdate xmlns:o="http://www.google.com/update2/request" version="GoogleTvEureka-0.1.0.0" updaterversion="GoogleTvEureka-0.1.0.0" protocol="2.0" ismachine="1">
  <o:os version="3.8.13" platform="Linux" sp=""></o:os>
  <o:app appid="{6117439b-1508-4065-9e69-2a006d8f7730}" version="0" lang="en-US" track="stable-channel" board="joplin-b4" hardware_class="">
    <o:updatecheck targetversionprefix=""></o:updatecheck>
  </o:app>
</o:gupdate>
```

Response (`HTTP 200 OK`):
```xml
<?xml version="1.0" encoding="UTF-8"?><gupdate xmlns="http://www.google.com/update2/response" protocol="2.0" server="prod"><daystart elapsed_days="7280" elapsed_seconds="4213"/><app appid="{6117439b-1508-4065-9e69-2a006d8f7730}" cohort="1::" cohortname="" status="ok"><updatecheck DisplayVersion="540761" DownloadRate="0" Foreground="false" RebootNow="true" codebase="https://redirector.gvt1.com/edgedl/googletv-eureka/stable-channel/ota.540761.tz_stable-channel.joplin-b4.306c410f30d96e6fdc4aa221a027510d17adf9ef.zip" fp="1.79180a0312bc8e583d5120894a80c20ffef046b83c5a7731d0d960da70572d32" hash="MGxBDzDZbm/cSqIhoCdRDRet+e8=" hash_sha256="79180a0312bc8e583d5120894a80c20ffef046b83c5a7731d0d960da70572d32" needsadmin="false" size="95990069" status="ok"/></app></gupdate>
```

---

## 2. Package Contents & Hardware/Build Verification

This is a **full** signed SignApk OTA zip (not a delta), containing complete flash images for every verified partition:

| Archive member | Size (bytes) | SHA-256 | Notes |
| --- | ---: | --- | --- |
| `system.img` | 90,353,664 | `17a3751e80f3ac7fa1cf575fa0f742bddc44de99c13ffd2e2f55ab4dbf07f55b` | SquashFS 4.0 LE (zlib, 89,637,091 B, 1244 inodes, 128 KiB block) + dm-verity hash tree |
| `boot.img` | 4,155,724 | `d63ecdd002b792d476aa4cbae6be1d37ca78200c860eb0635f7d07381b94b0d1` | Signed Marvell image (`ANDROID!` @ `0x14c`), XZ ARM zImage @ `0x6ac5`, XZ initramfs @ `0x25794c` |
| `tz_en.joplin-b4` | 1,238,016 | `40fe71cbcf0ce44e1b4651c46ca8b7e9992a8a0a83d3a2b27cc6c9189f273fcb` | TrustZone image (`TZ` / `TZ-B`) |
| `META-INF/com/google/android/update-binary` | 472,996 | `ad518b714ba29ffafd38bcdeffc62b363f29a12bfbfdab9cc1e72d68e7d8d62e` | OTA updater binary |
| `bootloader.joplin-b4` | 131,072 | `9cf883cda2cd971323097cd5f157b8fe7572fc3c0d7b5d0d73ba21edf73db0f0` | Prebootloader (`mtd1`) |
| `post-bootloader.joplin-b4` | 122,880 | `aea741e2e690e0ac00f76a94f8a9ed48c51c4035cf7dfbc4c2317e8ba412d873` | Postbootloader (`mtd4` / `mtd5`) |
| `META-INF/com/google/android/updater-script` | 1,452 | `8fd4f7107e9dc38673f6adeade346979a6b78f470189eb14a6709942dc78b113` | Asserts `ro.product.device == "mushroom"`, `ro.hardware == "joplin-b4"` |
| `META-INF/com/android/otacert` | 1,269 | `8c86a5370b42b9d8177a19d4eb06a844d25084997c2a0bd9454077f4f0c5baeb` | Signing certificate |
| `META-INF/com/android/metadata` | 290 | `9cf55470506e0beb78eb83a142e8ea69460c254e088c86f2df9c738386dd97ab` | `board=joplin-b4`, `pre-device=mushroom`, `build-version=540761` |

### Key Binaries Verified Inside `system.img`

| Path in SquashFS | Size (bytes) | SHA-256 | Verified details |
| --- | ---: | --- | --- |
| `/chrome/cast_shell` | 65,827,492 | `a7f5bc35dc42a10f602492564adfb3705cb1750f15b5490ce2ab3bbb39df81b2` | ELF 32-bit LSB PIE ARM EABI5 (`armhf`), BuildID `199b7e40822d8620ac53ffec8c4f260ced30a12e`, contains `Chrome/92.0.4515.0` |
| `/chrome/update_engine` | 873,920 | `443e38d4782f7820062cf4e6330c862182ce3135f51887d9ad11611743957aba` | Contains `GoogleTvEureka`, `https://tools.google.com/service/update2/json` |
| `/chrome/libhvc_perception_joplin.so` | 15,902,216 | `e5b51734e664324c59ccb68bd68e484dadcb472c37ac384ff7ac013e8177d7d3` | Joplin perception library |
| `/chrome/lib/libduocore.so` | 9,856,052 | `42dee5e96abd9355dcd616f4a58eb7b08aa5b2bb21bb84c4564a81ce83cff04f` | Duo core library |
| `/chrome/lib/libffmpeg.so` | 1,909,964 | `ccac6f3f930dab5fc90b6f2761c77d60f261ffe720679b5803f065bad1edda8c` | FFmpeg media library |

### Ground-Truth Cross-Checks Against Target Device (`Peter`)

- **`META-INF/com/android/metadata`:**
  ```
  board=joplin-b4
  build-description=540761 joplin-b4 user stable-channel
  build-type=user
  build-version=540761
  post-build=google/mushroom/mushroom:3.78/3.78_shortlived_522686_ff/540761:user/test-keys
  post-timestamp=1781234529
  pre-device=mushroom
  release-track=stable-channel
  retail-demo=false
  ```
- **Initramfs properties (`boot.img` @ `0x25794c`, decompressed 3,756,544 B):**
  - `ro.product.model=Google Home Mini`
  - `ro.product.name=mushroom` / `ro.product.device=mushroom` / `ro.product.board=joplin-b4`
  - `ro.build.version.release=3.78` / `ro.build.version.incremental=540761`
  - `ro.build.date=Fri Jun 12 03:22:09 UTC 2026` (`ro.build.date.utc=1781234529`)
  - `ro.build.fingerprint=google/mushroom/mushroom:3.78/3.78_shortlived_522686_ff/540761:user/release-keys`
  - `ro.build.have_selinux=false`, `ro.build.trustzone=enabled`
- **Kernel binary (`boot.img` @ `0x6ac5`, decompressed 7,237,056 B):**
  - Banner: `Linux version 3.8.13+ (user@host) (gcc version 4.9.x 20150123 (prerelease) (4.9.2_cos_gg_4.9.2-r278-ac6128e0a17a52f011797f33ac3e7d6273a9368d_4.9.2-r278) ) #0 SMP PREEMPT Fri Sep 20 22:55:27 2024 +0000 (88cfbabb)`
  - Built-in subsystems observed via strings: `yaffs` (294 matches), `dm_verity` / `verity_verify_io` (15 matches), `squashfs` (40 matches).
- **`/bin/cast_receiver.sh` inside `system.img`:**
  - Confirms `--omaha-prod-app-id="{6117439b-1508-4065-9e69-2a006d8f7730}"`
  - Confirms `--omaha-beta-app-id="{2d48982d-9e85-4967-ae79-d90741e5a523}"`
  - Confirms `--setup-ssid-suffix=o` (matches Peter's live `setup.ssid_suffix: "o"` in `eureka_info`).

---

## 3. Complete Log of Probes & URLs Attempted (Positive & Negative)

### A. Google Omaha (`update2`) Endpoints

| Endpoint | AppID | Track | Board | Version | HTTP / Result |
| --- | --- | --- | --- | --- | --- |
| `POST https://tools.google.com/service/update2` | `{45ab3f62-be86-44be-9799-faa6a1229396}` (Chromecast 1st gen) | `stable-channel` | `eureka-b3` | `12940` / `0` | `200 OK` — `status="ok"`, `DisplayVersion="159268"`, `ota.159268.stable-channel.eureka-b3.*.zip` (91,055,663 B) |
| `POST https://clients2.google.com/service/update2` | `{45ab3f62-be86-44be-9799-faa6a1229396}` | `stable-channel` | `eureka-b3` | `12940` | `200 OK` — identical `DisplayVersion="159268"` response |
| `POST https://tools.google.com/service/update2` | `{45ab3f62-be86-44be-9799-faa6a1229396}` | `stable-channel` | `mushroom`, `mushroom-b1..b4`, `mushroom-dvt`, `mushroom-pvt`, `mushroom-mp`, `h0a`, `H0A`, `h0a-b1`, `home-mini`, `google-home-mini`, `chirp`, `estelle`, `anchovy`, `pineapple`, `hendrix`, `eureka-b4`, `joplin`, `joplin-b1..b3` | `100000` / `0` | `200 OK` — `status="noupdate"` (wrong AppID/board pair) |
| `POST https://tools.google.com/service/update2` | **`{6117439b-1508-4065-9e69-2a006d8f7730}`** (Home Mini prod) | **`stable-channel`** | **`joplin-b4`** | **`0`** | **`200 OK` — `status="ok"`, `DisplayVersion="540761"`, `size="95990069"`, `ota.540761.tz_stable-channel.joplin-b4.306c410f30d96e6fdc4aa221a027510d17adf9ef.zip`** |
| `POST https://tools.google.com/service/update2` | `{6117439b-1508-4065-9e69-2a006d8f7730}` | `stable-channel` | `joplin`, `mushroom`, `mushroom-b1..b4`, `earth`, `earth-b1..b4`, `chirp`, `chirp-b1..b4`, `anchovy`, `hendrix`, `pineapple` | `0` | `200 OK` — `status="noupdate"` |
| `POST https://tools.google.com/service/update2` | `{6117439b-1508-4065-9e69-2a006d8f7730}` | `tz_stable-channel`, `beta-channel`, `preview-channel`, `dev-channel`, `canary-channel`, `dogfood-channel` | `joplin-b4` (and above boards) | `0` | `200 OK` — `status="noupdate"` |
| `POST https://tools.google.com/service/update2` | `{2d48982d-9e85-4967-ae79-d90741e5a523}` (Home Mini beta) | `stable-channel` | `joplin-b4` | `0` | `200 OK` — `status="ok"`, identical `DisplayVersion="540761"` `joplin-b4` zip |
| `POST https://tools.google.com/service/update2` | `{2d48982d-9e85-4967-ae79-d90741e5a523}` | `beta-channel`, `preview-channel` | `joplin-b4` | `0` | `200 OK` — `status="noupdate"` |

### B. Direct CDN Checks (`gvt1.com`)

| URL | Method | Result |
| --- | --- | --- |
| `https://redirector.gvt1.com/edgedl/googletv-eureka/stable-channel/ota.540761.tz_stable-channel.joplin-b4.306c410f30d96e6fdc4aa221a027510d17adf9ef.zip` | `GET` (`curl -L`) | `302` → `200 OK`, downloaded `95,990,069` bytes (`target/fw-3.78.540761.zip`), SHA-256 verified |
| `http://redirector.gvt1.com/edgedl/googletv-eureka/stable-channel/ota.195690.tz_stable-channel.joplin-b4.2e7143a9517a187d6129630e992a528c8abb053a.zip` | `HEAD` | `302 Found` → `rr4---sn-npoldne7.gvt1.com` (older `joplin-b4` build `195690` still live on CDN; not needed since `540761` acquired) |
| `http://redirector.gvt1.com/edgedl/googletv-eureka/stable-channel/ota.467165.tz_stable-channel.earth-b4.4cd5d9ed4706c6d4f34265b1377d1cb73cfc024a.zip` | `HEAD` | `302 Found` → `rr1---sn-npoeenez.gvt1.com` (`earth-b4` board, distinct from `joplin-b4`) |

### C. Archive.org / Wayback Machine CDX Queries

| Query | Result |
| --- | --- |
| `https://web.archive.org/cdx/search/cdx?url=redirector.gvt1.com/edgedl/googletv-eureka/*` | `200 OK` — returned 2 archived URLs: `ota.195690.tz_stable-channel.joplin-b4.*.zip` and `ota.467165.tz_stable-channel.earth-b4.*.zip` (key lead confirming `tz_stable-channel.joplin-b4` naming) |
| `https://web.archive.org/cdx/search/cdx?url=dl.google.com/googletv-eureka/*` | `200 OK` — returned 3 legacy 2013 `eureka-b3` URLs (`12726`, `12819`, `12840`) |
| `https://web.archive.org/cdx/search/cdx?url=edgedl.me.gvt1.com/edgedl/googletv-eureka/*` | `200 OK` — returned 9 `gotham-pvt-a/b` (Stadia controller) `.bin` URLs |
| `https://web.archive.org/cdx/search/cdx?url=ota.googlezip.net/*mushroom*` | `200 OK` — `[]` (no results) |
| `https://web.archive.org/cdx/search/cdx?url=*gvt1.com/edgedl/googletv-eureka/*` | Timed out after 15s (wildcard prefix) |

### D. GitHub & Researcher Reference Checks

| URL | Result |
| --- | --- |
| `https://api.github.com/repos/juniperchow/unbrick-google-home-mini` | `404 Not Found` (repo deleted or private) |
| `https://api.github.com/orgs/team-eureka/repos` | `200 OK` — 16 repos; inspected `team-eureka/ChromeCast-OTA` (`chromecast-ota` uses custom `ota.team-eureka.com/ota/update.php`, Chromecast 1st gen only) |
| `https://api.github.com/users/courk/repos` | `200 OK` — `courk/gmini-linux`, `courk/Nandbug-Hardware`, `courk/NandBug-Software`, `courk/yaffs2-poc` (kernel source & exploit tooling, no stock OTA zip) |
| `https://courk.cc/running-custom-code-google-home-mini-part1` & `part2` | `200 OK` — confirmed Marvell Armada 1500 Mini Plus + Linux 3.8.13 + YAFFS2 + NAND layout; linked Google OSS kernel tarball (`drive.google.com`) |

### E. Live Device Probes (`Peter` — `127.0.0.1:28008` HTTP / `127.0.0.1:28443` HTTPS, read-only)

| Path | `:28008` (HTTP) | `:28443` (HTTPS) | Notes |
| --- | --- | --- | --- |
| `GET /setup/eureka_info` | `200` (`1256 B`) | `200` (`1256 B`) | Summary JSON; `cast_build_revision: "3.78.540761"` |
| `GET /setup/eureka_info?options=detail&params=build_info,setup,opt_in` | (stripped on HTTP) | `200` | Confirmed `system_build_number: "540761"`, `release_track: "stable-channel"`, `preview_channel_state: 0`, `setup.ssid_suffix: "o"` |
| `GET /setup/ota` | `404` (`0 B`) | `404` (`0 B`) | Not present |
| `GET /setup/update` | `404` (`0 B`) | `404` (`0 B`) | Not present |
| `GET /setup/update_info` | `404` (`0 B`) | `404` (`0 B`) | Not present |
| `GET /setup/check_update` | `404` (`0 B`) | `404` (`0 B`) | Not present |
| `GET /setup/ota_status` | `404` (`0 B`) | `404` (`0 B`) | Not present |
| `GET /setup/factory_reset_test` | `404` (`0 B`) | `404` (`0 B`) | Not present |
| `GET /setup/pair` | `404` (`0 B`) | `404` (`0 B`) | Not present |
| `GET /setup/reboot` | `405` (`0 B`) | `405` (`0 B`) | POST-only (auth-gated per F32) |
| `GET /setup/get_eureka_info` | `404` (`0 B`) | `404` (`0 B`) | Not present |
| `GET /setup/build_info` | `404` (`0 B`) | `404` (`0 B`) | Not present |
| `GET /setup/device_info` | `404` (`0 B`) | `404` (`0 B`) | Not present |
| `GET /setup/system_info` | `404` (`0 B`) | `404` (`0 B`) | Not present |
