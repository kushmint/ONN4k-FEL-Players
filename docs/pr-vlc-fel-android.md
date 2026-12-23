# libdvfelplay: support the onn 4K Pro (2nd gen, S7D)

Opened as https://github.com/signde/vlc-fel-android/pull/1 on 2026-12-16. Current text:

---

This adds the onn 4K Pro (2nd gen, Amlogic S905X5M / S7D, Android TV 14) to the hardware-composer path. The S7D Dolby Vision core composes FEL the same way as the Cube 3. The kernel side is a separate S7D port of `dvfel` with the same ioctl API (`/dev/dvfel`), loaded by its own Magisk module: https://github.com/kushmint/ONN4k-Dolby-Vision-FEL

Changes (libdvfelplay only; nothing changes on sc2 or Gazelle):

- **Board `s7d` uses the hardware composer**, next to `sc2` and `gazelle` in `UsesHardwareComposer()`.
- **EL decoder `c2.amlogic.hevc.decoder` on `s7d`.** The onn has no OMX `awesome` decoder, only Codec2.
- **No module installer on `s7d`.** As on Gazelle, the Magisk module loads the kernel module, so `dvfp_module_install` only checks that it can be used. The error message is no longer Gazelle-specific.
- **EL time snap.** The S7D Codec2 decoder returns rounded output times (`8257999` for `8258000`). With an exact lookup, those frames had no RPU CRC and the kernel's exact time pairing failed. On `s7d`, `Sc2Queue` tries the exact lookup first and uses `FindPts` (the existing 1 ms tolerance) only if that fails, then queues the EL with the matched committed time. SC2 and Gazelle keep the exact lookup. The lookup is in `src/pts_lookup.h`, with a host test in `test/pts_lookup_test.cpp`.
- **EL buffers on `s7d`: 2 reader images and 7 buffers by default** (`debug.dvfp.sc2_images` / `debug.dvfp.sc2_buffers`; Gazelle keeps 1 / 6). The display holds each EL for about two frame periods (on screen, then until the next frame replaces it), which is 83 ms at 24 Hz. With 1 / 6 the EL decoder was only about one frame ahead, and at 24 Hz frames went out without their EL (green flashes in LLDV). 7 buffers with 1 image stalls the decoder because it has no buffer to decode into, so both values change together. On `s7d`, `debug.dvfp.sc2_buffers` accepts up to 11; the limit stays 7 on SC2 and Gazelle. The onn module sets 11 at boot together with `vendor.media.c2.vdec.margin=20`: the EL decoder runs short of output buffers at keyframes, and that showed as a repeated frame about once per GOP at 24 Hz. The default stays 7, because 11 without the larger margin lets the EL decoder reuse buffers that are still on display.
- **No FEL session while the module's output is off (`s7d`).** Newer onn modules publish their output in `debug.dvfel.output` (`displayled`, `lldv` or `off`). With `off`, `dvfp_available()` returns 0 and the player uses its normal path. A FEL session with the Dolby Vision core switched off gave a green picture. Older modules don't set the property.

Tested on the onn 4K Pro with your VLC FEL v0.1.0 APK, only `libdvfelplay.so` replaced (debug-signed), with the module's settings (margin 20, 11 buffers), in LLDV (DV signalled as HDR10, 4:2:2 12-bit) to a non-DV display and in display-led DV:

- `DV FEL All Layers Test`: "Profile 7 (FEL), FEL composition". The EL letterbox edges show up in VDIN captures (edge score 2.4-3.0, about 0.2 without FEL).
- Grinch P7 FEL at 60 Hz: composer in FEL mode, every base-layer frame paired, no lost frames outside seeks, and seeks come back with FEL.
- Same clip with the output forced to 23.976 Hz: every frame paired, about 0 lost after startup (VLC doesn't switch the refresh rate itself).
- Your FEL metadata test clip (single-track dual-layer MP4): every frame paired, no frames without EL. The pulsing near the end is not FEL: it follows the clip's L4 metadata in the box's CM v2.9 mapping and goes away when CM v4.0 metadata is added.

Rechecked after rebasing onto 4b0b54a (with your vsync-midpoint cadence change), LLDV, from 15 s to 45 s of each play:

- VLC, Grinch at 60 Hz and forced 23.976 Hz: 725-726 frames paired, 0 without EL, 0 lost.
- VLC, `DV FEL All Layers Test`: FEL composition, edge score 2.4-3.1.
- Kodi FEL with this library, Grinch at 23.976 Hz: 727 paired, 0 without EL, 0 lost; your metadata test clip: 725 paired, 0 without EL, 0 lost.

After the review changes, on a Dolby Vision TV:

- VLC, Grinch at 60 Hz and forced 24 Hz, 50 s each, twice (before the output check was added): 0 lost and 0 without EL outside startup and seeks.
- VLC with the final library, LLDV on an HDR10 TV, the same clip at 60 Hz and forced 24 Hz: 0 lost and 0 without EL in steady playback; 10-17 lost at the start and 27-37 at a seek.
- VLC with the module's output off: Grinch plays as profile 8.1.
- Kodi FEL with the final library, Grinch at 24 and 60 Hz, on the Dolby Vision TV and in LLDV on an HDR10 TV: 0 lost and 0 without EL in steady playback.
- Not tested on a Cube 3.

At 60 Hz, use onn module v2026.12.22.4 or later: with older ones, VLC can show green flashes at 60 Hz (a module bug).
