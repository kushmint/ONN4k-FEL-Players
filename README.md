# ONN4k-FEL-Players

> **These builds are retired. Please use [signde](https://github.com/signde)'s own players, which now support the onn 4K Pro:**
>
> - **VLC FEL:** [signde/vlc-fel-android releases](https://github.com/signde/vlc-fel-android/releases)
> - **Kodi FEL:** [signde/xbmc releases](https://github.com/signde/xbmc/releases)
>
> The onn changes from this repo are merged there, and new versions come from signde. In my test a TrueHD clip played at full
> speed in signde's VLC FEL v0.1.3; in the VLC build from here it ran at about half speed.
>
> **Already using the VLC or Kodi from here?** signde's builds have a different signing key, so Android can't install them over
> these. [onn Updater](https://github.com/kushmint/ONN4k-Module-Updater/releases/latest) moves you to signde's builds on the onn
> itself and keeps your settings (needs Magisk root). It can't do that if another profile on the onn has used that player.
> Without it, uninstall the old player first, which removes its settings.
>
> The old releases and the notes below stay here for reference.

**Experimental. Use at your own risk.**

Dolby Vision Profile 7 **FEL** (full enhancement layer) playback on the **onn 4K Pro (2nd gen, `jarvis2`, Amlogic
S905X5M / S7D)** with [signde](https://github.com/signde)'s VLC FEL and Kodi FEL players. The players are signde's
apps with the onn changes added; the FEL work itself happens in the onn `dvfel` kernel module:
**[ONN4k-Dolby-Vision-FEL](https://github.com/kushmint/ONN4k-Dolby-Vision-FEL)**
([releases](https://github.com/kushmint/ONN4k-Dolby-Vision-FEL/releases)). Install the module first; the players
need it for FEL.

| FEL active (notice from the module's settings app) | VLC FEL on the "DV FEL All Layers Test" clip (video plane capture) |
|---|---|
| ![FEL notice: Dolby Vision FEL, LLDV 499 nits, sent as HDR10](docs/img/fel-overlay.png) | ![All Layers Test clip with the FEL layer composed](docs/img/vlc-fel-all-layers-test.png) |

## Credits

These builds only adapt other people's work to the onn. Credit for the players and the FEL path goes to:

- [djnice](https://github.com/djnice): the original VLC FEL for Android and its FEL library `libdvfelplay`, and the
  `dvfel` kernel module design. signde's VLC FEL is a fork of djnice's; both players here use the library.
- [signde](https://github.com/signde): VLC FEL and Kodi FEL for the Fire TV Cube 3
  ([vlc-fel-android](https://github.com/signde/vlc-fel-android), [xbmc](https://github.com/signde/xbmc)), which
  these builds are based on.
- [Team CoreELEC](https://coreelec.org): copyright holder of `libdvfelplay`.
- [quietvoid](https://github.com/quietvoid): `libdovi` ([dovi_tool](https://github.com/quietvoid/dovi_tool)), used
  by `libdvfelplay` for the RPU.
- [VideoLAN](https://www.videolan.org) (VLC) and [Team Kodi](https://kodi.tv) (Kodi).

The module has its own credits in its repository.

## Requirements

- onn 4K Pro (2nd gen), rooted with Magisk.
- The onn `dvfel` Magisk module, **2026.11.26.10 or later**:
  [ONN4k-Dolby-Vision-FEL latest release](https://github.com/kushmint/ONN4k-Dolby-Vision-FEL/releases/latest) (currently v2026.12.23.1).
  Use v2026.12.23.1 or later for the fixes at 60 Hz and with the output switched off.
  It sets the decoder buffers that make FEL smooth at 23.976/24 Hz. Older modules still work with these players,
  with the old behaviour: from 2026.11.20.15 they play FEL at 24 Hz with a visible stutter (a frame repeated about
  once every few seconds, mostly on display-led DV); 2026.11.20.14 plays FEL, but Kodi then stays at the current
  refresh rate.
- A way to install APKs: adb from a computer, or a downloader / file manager app on the box.
- Dolby Vision Profile 7 FEL files (for example UHD Blu-ray remuxes in MKV).

## Install

1. **Module:** download `onn-dvfel-magisk-<version>.zip` from the module's
   [releases](https://github.com/kushmint/ONN4k-Dolby-Vision-FEL/releases/latest), install it in Magisk
   (Modules → Install from storage) and reboot. Its README covers the output modes (display-led DV or LLDV for TVs
   without Dolby Vision) and the settings app.
2. **Players:** download signde's [VLC FEL](https://github.com/signde/vlc-fel-android/releases) and/or
   [Kodi FEL](https://github.com/signde/xbmc/releases) and install them. They install next to the stock apps as **VLC FEL**
   (`org.videolan.vlc.fel`) and **Kodi FEL** (`org.xbmc.kodi.fel`). Android may ask to allow installs from that source.

   With adb (enable Developer options → USB/network debugging on the box first):

   ```sh
   adb connect <box IP>
   adb install -r VLC-FEL-<version>.apk
   adb install -r Kodi-Piers-FEL-<version>.apk
   ```

3. **Kodi:** allow it to read your files. In Android's app settings, give Kodi FEL "All files access", or with adb:

   ```sh
   adb shell appops set org.xbmc.kodi.fel MANAGE_EXTERNAL_STORAGE allow
   ```

   For 24p films, set Settings → Player → Videos → *Adjust display refresh rate* to *On start/stop*.
4. **VLC:** open VLC FEL once with the remote and finish its TV setup screens. Until then it stays on the splash screen
   when a video is opened from another app or adb.

Updating: use onn Updater, or install signde's newer APK over signde's older one (`adb install -r`). Settings and libraries are kept.

## Use

Play a Profile 7 FEL file in VLC FEL or Kodi FEL. The module's settings app shows the notice above when FEL is
active. Kodi FEL logs "MediaCodec: Fire TV hardware FEL active" in kodi.log when it uses the FEL path.

## Changes in v2026.12.23

- **Kodi: a picture for profile 7 when FEL isn't available.** With the module's output switched off (and, by the same
  code, without the module), Kodi showed no picture for profile 7 films (FEL and MEL) when Android lists the TV as
  Dolby Vision, unless Kodi's Dolby Vision compatibility mode was on: it picked the AV1 Dolby Vision decoder. That is the
  case on Dolby Vision TVs, and on HDR10 TVs after LLDV was used since the last restart. It now converts them to profile 8.1.
- **Both players: no FEL while the module's output is off** (module v2026.12.23.1 or later). A FEL film with the output
  off could show a green picture. Films now play as profile 8.1 on a Dolby Vision TV and as HDR10 on an HDR10 TV.
- **Kodi is rebuilt on signde's latest `Piers`** (be5c1d2), with an onn section in its README and a startup message that
  names the onn.
- Library changes from signde's review: exact enhancement-layer times first, the 1 ms tolerance only as a fallback.
- Checked on two boxes, on TVs with Dolby Vision and on an HDR10 TV (LLDV): Kodi FEL at 24 and 60 Hz, 50 s each, with no
  lost frames and none without EL in steady playback, and 3-5 lost at a seek. Profile 8.1 and MEL play as Dolby Vision. VLC FEL at
  60 Hz (both boxes) and forced 24 Hz (one box): the same in steady playback, with 9-17 frames lost at the start and 27-37 at a seek.
  Not tested with these builds: SDR-only TVs, and starting the box with the output off.
- **VLC at 60 Hz:** green flashes in FEL films were a module bug, fixed in module v2026.12.23.1.

## Changes in v2026.12.16

- **FEL library updated to signde's latest** (vlc-fel-android `gazelle-fel` 4b0b54a). It brings djnice's frame-cadence
  fix (from his vlc-fel-android v0.2.16-poc, backported by signde): when a frame's timestamp lands near the middle
  between two vsyncs, the library uses the previous frame's slot to pick one, so timing jitter no longer puts two
  frames on the same vsync. Both players carry the new library; nothing else changes (Kodi FEL is the same build
  with the library replaced).
  Checked on both boxes with module 2026.12.05.2 (kernel module 2026.12.04.1), 30 s of steady play each: VLC FEL
  at 60 Hz and forced 23.976 Hz, Kodi FEL at 23.976 Hz and signde's FEL metadata test clip: every frame paired, none
  without EL, 0 lost (LLDV and display-led DV). FEL composition on the "All Layers Test" clip as before.
- **The onn changes are offered upstream** to signde:
  [vlc-fel-android #1](https://github.com/signde/vlc-fel-android/pull/1) (the library) and
  [xbmc #1](https://github.com/signde/xbmc/pull/1) (Kodi FEL).

## Changes in v2026.11.26

- **Smooth FEL at 23.976/24 Hz** with module 2026.11.26.10 or later, on display-led Dolby Vision and on LLDV. The
  stutter of earlier builds (a frame repeated about once a second to once every few seconds, worst on display-led DV)
  is gone: the enhancement-layer decoder ran out of output buffers at every keyframe, so the keyframe's EL came
  100+ ms late and the module had to hold the picture. The module now gives the decoder more buffers; the FEL
  library accepts the module's EL buffer setting (`debug.dvfp.sc2_buffers=11`; it was capped at 7).
  Full P7 FEL movie over SMB, Kodi FEL, display-led DV, 2160p24, 150 s plays: old module 89-176 repeated and 8-45
  lost frames, now 0-1 repeated, 0 lost, every frame with its EL. LLDV: 0 repeated, 0 lost. VLC FEL at forced 24 Hz:
  repeats 29 -> 7, lost 23 -> 0 per 70 s.
- **Kodi: Dolby Vision profile 8.1 (and other single-layer DV) plays as Dolby Vision.** Kodi used to send it to the
  plain HEVC decoder as HDR10 when the TV doesn't report Dolby Vision (LLDV setups); the box's HDR badge showed HDR10.
  It now takes the Dolby Vision decoder; the badge shows Dolby Vision.
- **Kodi: no green picture when FEL can't start** for a profile 7 file (for example a P7 file without its
  enhancement layer). It now converts the stream to profile 8.1 instead of passing the profile 7 metadata on raw.

Known: UHD Blu-ray ISOs / BDMV folders play as HDR10 in Kodi (Kodi drops the disc's Dolby Vision stream, also
upstream). Use MKV remuxes for Dolby Vision.

## Status

Tested on two onn 4K Pro boxes, module 2026.11.20.15, (v2026.11.26) 2026.11.26.10, (v2026.12.16) 2026.12.05.2 and (v2026.12.23) kernel module 2026.12.22.4: LLDV output (DV as HDR10,
4:2:2 12-bit) to a non-DV display, and display-led DV to a TV with Dolby Vision.

| Player | State |
|---|---|
| VLC FEL (`VLC-onn.apk`) | Works. FEL on the "DV FEL All Layers Test" clip and on a P7 FEL movie: every frame paired, no frame loss in playback, seeks recover with FEL. VLC doesn't switch the refresh rate itself; with the output forced to 23.976/24 Hz it mostly plays clean, with occasional bursts of a few lost frames per second for some seconds. Display-led DV (P7 FEL movie, 60 Hz): 30 s with every frame paired, none without EL, no frame loss. |
| Kodi FEL (`Kodi-onn.apk`) | Works. Built from source with `patches/onn-kodi.patch`. P7 FEL movie: every frame paired, seeks recover with FEL. Switches to 23.976/24 Hz with module 2026.11.20.15 or later; with 2026.11.26.10 at 2160p24: 0 frames lost and 0-1 repeated in 150 s of a full movie over SMB on display-led DV, none without EL; a few lost at startup and per seek. With a module older than .15 it stays at the current refresh rate (see below). Profile 8.1 / 5 play as Dolby Vision. Display-led DV: switches the TV to 2160p24, every frame paired, none without EL. The "All Layers Test" clip stalls Kodi (unsupported upstream as well). |

**Kodi and 24 Hz:** the onn firmware wakes SurfaceFlinger only 1 ms after the vsync when part of the screen is
composed by the GPU (Kodi's GUI layer is; VLC has no such layer). With FEL the present fence comes 2-5 ms after
the vsync, so SurfaceFlinger skipped about every third vsync, and at 23.976/24 Hz each skip dropped a frame.
Module 2026.11.20.15 sets `debug.sf.early_gl_phase_offset_ns=4000000` at boot (4 ms, the firmware's own offset
for frames without GPU composition). Kodi checks that setting: at 4 ms or more it switches the refresh rate as set
in Kodi; below that it keeps the current rate while FEL plays (24p at 60 Hz with the usual 3:2 cadence). Side
effect of the setting: a few more missed UI frames when an app starts cold; scrolling and app switching are
unaffected.

## What changes

**libdvfelplay** (`patches/onn-libdvfelplay.patch`, against signde/vlc-fel-android `gazelle-fel` 4b0b54a), used by both players:
- No FEL session on `s7d` while the module reports its output as off (`debug.dvfel.output`).
- Board `s7d` uses the Dolby Vision hardware composer, like `sc2` and `gazelle`.
- EL decoder `c2.amlogic.hevc.decoder` (the onn has no OMX decoder).
- No module installer on `s7d`; the Magisk module loads `dvfel`.
- The S7D Codec2 decoder returns rounded output times (8257999 for 8258000). The EL is queued with the matching
  committed time, so the kernel's exact pairing and the RPU lookup work.
- On the onn the EL decoder gets 2 reader images and 7 buffers (the display holds each EL for about two frame
  periods; with fewer, frames went out without their EL at 24 Hz). `debug.dvfp.sc2_buffers` accepts up to 11; the
  module sets 11 together with a larger decoder margin.

**Kodi** (`patches/onn-kodi.patch`, against signde/xbmc `Piers` be5c1d2): device checks accept `jarvis2`, profile 7
takes the DV decoder path on displays without DV (LLDV), FEL mode picks the `dvhe` decoder instead of the AV1 one,
the refresh rate stays put while hardware FEL is active unless SurfaceFlinger is set up for it (module
2026.11.20.15 or later), profile 8 also takes the DV decoder on the onn, and a profile 7 stream without a
FEL session is always converted to 8.1.

Details: `docs/pr-vlc-fel-android.md`, `docs/pr-xbmc.md` (the texts of the upstream pull requests
[vlc-fel-android #1](https://github.com/signde/vlc-fel-android/pull/1) and [xbmc #1](https://github.com/signde/xbmc/pull/1)).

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
  `SEEK=n` adds n forward seeks from 20 s, `TRACE=1` samples the counters and the display mode every second,
  `DV=s` logs 2 s of Dolby Vision and video_composer activity from second s.
- `tests/fix_clip_pts.py`: rebuilds a test clip whose video timestamps were lost in a raw HEVC remux (decode-order
  times on a B-frame stream make players drop about a third of the frames), taking the times from the source MKV.
- `tests/feldet.py`: FEL check on VDIN captures of the "All Layers Test" clip (edge score ~0.2 without FEL, 2.6+ with FEL).

## License

GPL-2.0-or-later, like the code it patches (see `LICENSE`). The player sources are at
[signde/vlc-fel-android](https://github.com/signde/vlc-fel-android) and [signde/xbmc](https://github.com/signde/xbmc).
Dolby, Dolby Vision and the double-D symbol are trademarks of Dolby Laboratories; this project is not affiliated with
Dolby, onn / Walmart, Amlogic, VideoLAN or the Kodi Foundation.
