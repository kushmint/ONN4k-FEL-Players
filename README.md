# ONN4k-FEL-Players

**Experimental. Use at your own risk.**

Dolby Vision Profile 7 **FEL** playback on the **onn 4K Pro (2nd gen, `jarvis2`, Amlogic S905X5M / S7D)** with
[signde](https://github.com/signde)'s VLC FEL and Kodi FEL players. The players are signde's release APKs with
the onn changes swapped in. All credit for the players and the FEL path goes to signde, djnice, Team CoreELEC
and VideoLAN / Team Kodi.

## Requirements

- onn 4K Pro (2nd gen), rooted with Magisk.
- The onn `dvfel` kernel module (Magisk module), version 2026.11.19.5 or later, loaded so that `/dev/dvfel` exists.
  It is a separate project and not part of this repo.

## Status

| Player | State |
|---|---|
| VLC FEL (`VLC-onn.apk`) | Works. FEL composition on the "DV FEL All Layers Test" clip (7 of 7 plays) and a P7 FEL movie (800 of 803 base-layer frames paired, no frame loss). Tested with LLDV output (DV as HDR10, 4:2:2 12-bit) to a non-DV display; display-led DV output with VLC is untested. |
| Kodi FEL (`Kodi-onn-test.apk`) | Test build, partial. FEL is active, but only ~85% of base-layer frames are paired and Kodi drops frames. The "All Layers Test" clip stalls Kodi (unsupported upstream as well). |

Known issue: a short green flash when playback stops (kernel side, open).

## Install

APKs are on the [Releases](../../releases) page. Both are debug-signed and install next to the stock apps
(`org.videolan.vlc.fel`, `org.xbmc.kodi.fel`).

```sh
adb install -r VLC-onn.apk
adb install -r Kodi-onn-test.apk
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

**Kodi** (`patches/onn-kodi.patch`, against signde/xbmc `Piers` 870b10cab4): device checks accept `jarvis2`, profile 7
takes the DV decoder path on displays without DV (LLDV), and FEL mode picks the `dvhe` decoder instead of the AV1 one.
The Kodi test APK applies the same changes as binary patches to `libkodi.so` and `classes.dex`; the source patch
itself has not been compiled.

Details: `docs/pr-vlc-fel-android.md`, `docs/pr-xbmc.md`.

## Build

`scripts/repack.sh [vlc] [kodi]` swaps a built `libdvfelplay.so` (env `LIB=`) into signde's release APKs, zipaligns
and signs them. It expects signde's APKs in `apks/signde/`, a `debug.keystore` in the repo root and the Android SDK
build tools from the kernel project (env `PORT=`). The Kodi build also needs the patched `libkodi.so` / `classes.dex`,
which are not in this repo.

## Tests

- `tests/player_play_device.sh <vlc|kodi> <clip> <label> [capture second]`: one play as root on the box; saves dvfel
  stats, registers, VDIN captures, logcat and dmesg to `/sdcard/players/<label>`.
- `tests/feldet.py`: FEL check on VDIN captures of the "All Layers Test" clip (edge score ~0.2 without FEL, 2.6+ with FEL).

## License

GPL-2.0-or-later, like the code it patches (see `LICENSE`). The player sources are at
[signde/vlc-fel-android](https://github.com/signde/vlc-fel-android) and [signde/xbmc](https://github.com/signde/xbmc).
