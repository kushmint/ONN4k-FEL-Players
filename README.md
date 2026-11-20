# ONN4k-FEL-Players

**Experimental. Use at your own risk.**

Dolby Vision Profile 7 **FEL** playback on the **onn 4K Pro (2nd gen, `jarvis2`, Amlogic S905X5M / S7D)** with
[signde](https://github.com/signde)'s VLC FEL and Kodi FEL players. The players are signde's release APKs with
the onn changes swapped in. All credit for the players and the FEL path goes to signde, djnice, Team CoreELEC
and VideoLAN / Team Kodi.

## Requirements

- onn 4K Pro (2nd gen), rooted with Magisk.
- The onn `dvfel` kernel module (Magisk module), version 2026.11.20.14 or later, loaded so that `/dev/dvfel` exists.
  It is a separate project and not part of this repo.

## Status

Tested on an onn 4K Pro with LLDV output (DV as HDR10, 4:2:2 12-bit) to a non-DV display, module 2026.11.20.14.

| Player | State |
|---|---|
| VLC FEL (`VLC-onn.apk`) | Works. FEL on the "DV FEL All Layers Test" clip and on a P7 FEL movie: every frame paired, no frame loss in playback, seeks recover with FEL. Also clean with the output forced to 24 Hz. Display-led DV output with VLC is untested. |
| Kodi FEL (`Kodi-onn.apk`) | Works. Built from source with `patches/onn-kodi.patch`. P7 FEL movie: every frame paired, no frame loss in playback, seeks recover with FEL. While FEL is active Kodi stays at the current refresh rate (60 Hz) instead of switching to 24 Hz (see below). The "All Layers Test" clip stalls Kodi (unsupported upstream as well). |

**Kodi and 24 Hz:** with hardware FEL at a 23.976/24 Hz output, about a third of Kodi's frames are lost in the onn's video path (VLC isn't affected). So the onn Kodi build keeps the current rate while FEL plays; non-FEL videos still switch as set in Kodi. 24p at 60 Hz has the usual 3:2 cadence.

## Install

APKs are on the [Releases](../../releases) page. Both are debug-signed and install next to the stock apps
(`org.videolan.vlc.fel`, `org.xbmc.kodi.fel`).

```sh
adb install -r VLC-onn.apk
adb install -r Kodi-onn.apk
# Kodi, after install or reboot:
adb shell appops set org.xbmc.kodi.fel MANAGE_EXTERNAL_STORAGE allow
```

## What changes

**libdvfelplay** (`patches/onn-libdvfelplay.patch`, against signde/vlc-fel-android `gazelle-fel`), used by both players:
- Board `s7d` uses the Dolby Vision hardware composer, like `sc2` and `gazelle`.
- EL decoder `c2.amlogic.hevc.decoder` (the onn has no OMX decoder).
- No module installer on `s7d`; the Magisk module loads `dvfel`.
- The S7D Codec2 decoder returns rounded output times (8257999 for 8258000). The EL is queued with the matching
  committed time, so the kernel's exact pairing and the RPU lookup work.
- On the onn the EL decoder gets 2 reader images and 7 buffers (the display holds each EL for about two frame
  periods; with fewer, frames went out without their EL at 24 Hz).

**Kodi** (`patches/onn-kodi.patch`, against signde/xbmc `Piers` 870b10cab4): device checks accept `jarvis2`, profile 7
takes the DV decoder path on displays without DV (LLDV), FEL mode picks the `dvhe` decoder instead of the AV1 one,
and the refresh rate stays put while hardware FEL is active.

Details: `docs/pr-vlc-fel-android.md`, `docs/pr-xbmc.md`.

## Build

- **VLC:** `scripts/repack.sh` swaps a built `libdvfelplay.so` (env `LIB=`) into signde's VLC FEL release APK,
  zipaligns and signs it. It expects signde's APK in `apks/signde/`, a `debug.keystore` in the repo root and the
  Android build tools (env `PORT=`, the kernel project with its SDK).
- **Kodi:** `scripts/build_kodi.sh` clones signde/xbmc `Piers`, applies `patches/onn-kodi.patch` and builds the APK
  (Kodi's dependencies, then Kodi; about 2 h the first time, ~40 GB on an ext4 disk). See the script header.
- **libdvfelplay:** signde/vlc-fel-android `gazelle-fel` with `patches/onn-libdvfelplay.patch`, built for
  armeabi-v7a (NDK r28c, API 26) with libdovi 3.3.2.

## Tests

- `tests/player_play_device.sh <vlc|kodi> <clip> <label> [capture second]`: one play as root on the box; saves dvfel
  stats, registers, video_composer counters, VDIN captures, logcat and dmesg to `/sdcard/players/<label>`.
  `SEEK=n` adds n forward seeks from 20 s, `TRACE=1` samples the counters and the display mode every second.
- `tests/feldet.py`: FEL check on VDIN captures of the "All Layers Test" clip (edge score ~0.2 without FEL, 2.6+ with FEL).

## License

GPL-2.0-or-later, like the code it patches (see `LICENSE`). The player sources are at
[signde/vlc-fel-android](https://github.com/signde/vlc-fel-android) and [signde/xbmc](https://github.com/signde/xbmc).
