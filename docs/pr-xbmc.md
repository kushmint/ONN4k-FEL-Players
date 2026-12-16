# [android] Kodi FEL: support the onn 4K Pro (2nd gen, S7D)

Opened as https://github.com/signde/xbmc/pull/1 on 2026-12-16. Text as posted:

---

This lets Kodi FEL use the hardware FEL path on the onn 4K Pro (`jarvis2`, board `s7d`), together with the libdvfelplay change in [signde/vlc-fel-android#1](https://github.com/signde/vlc-fel-android/pull/1). The kernel side is the onn dvfel Magisk module: https://github.com/kushmint/ONN4k-Dolby-Vision-FEL

Every change is limited to `jarvis2`, so nothing changes on the Cube 3:

1. **`Splash.java.in`**: accept `jarvis2` with manufacturer `onn` as well as the Cube 3.
2. **FEL device check**: `CJNIBuild::DEVICE == "gazelle"` also accepts `"jarvis2"`.
3. **Display without DV (LLDV)**: the onn module can send FEL as low-latency DV, signalled as HDR10 (4:2:2 12-bit), to displays without DV. Android then reports only HDR10/HLG, so `displaySupportsDovi` is false and profile 7 never reaches the FEL path. On `jarvis2`, profile 7 with a render surface, no crypto and `CAndroidFEL::IsAvailable()` takes the DV decoder path anyway (`felWithoutDisplayDovi`).
4. **Decoder choice**: in FEL mode no profile is set, so Kodi takes the first `video/dolby-vision` decoder. On the onn that is `c2.amlogic.dolby-vision.dav1.decoder` (AV1), and the base layer never reaches the DV pairing. On `jarvis2`, FEL mode asks for `DolbyVisionProfileDvheSt`, which selects `c2.amlogic.dolby-vision.dvhe.decoder`.
5. **Refresh-rate guard**: Kodi switches to 23.976/24 Hz for hardware FEL only when `debug.sf.early_gl_phase_offset_ns` is at least 4 ms (`CAndroidFEL::RefreshRateSwitchSafe()`, header-only). Below that it keeps the current rate while FEL is active: `VideoPlayer::OpenVideoStream` leaves a profile 7 stream with an EL to the render manager, and `CRenderManager::UpdateResolution` skips the switch while the FEL status is "FEL decoder active". If FEL doesn't start, the switch happens there as usual.
   Why: on Android 14, SurfaceFlinger skips a vsync when the previous present fence hasn't signalled by the time it wakes up. At 23.976/24 Hz every vsync carries a new frame, so a skipped vsync makes two buffers due at the next one and SurfaceFlinger drops the older. Kodi's GUI SurfaceView is GPU (CLIENT) composed, which puts SurfaceFlinger in its "early GL" vsync config, and the onn firmware sets that offset to 1 ms while the DV path signals the present fence 2-5 ms after the vsync. Result: about a third of the frames lost (perfetto: `PrevFramePending` on 46 of 135 SurfaceFlinger wakes in 6 s). VLC has no CLIENT layer and gets the normal 4 ms offset, and at 60 Hz 24p frames are 2-3 vsyncs apart, so neither showed it. The onn module sets the offset to 4 ms (the firmware's normal SurfaceFlinger offset) at boot. With an older module, Kodi stays at 60 Hz.
6. **Single-layer DV on the onn**: profile 8 on `jarvis2` (with `CAndroidFEL::IsAvailable()`, render surface, no crypto) also takes the `dvhe` decoder path on displays without DV, like profile 7. Before, Kodi sent it to `c2.amlogic.hevc.decoder` as HDR10; now the box outputs Dolby Vision. Profile 5 already took the DV path.
7. **FEL fallback converts to 8.1 on the onn**: when FEL can't start for a profile 7 stream ("FEL unavailable for this stream; using Kodi DV path"), `jarvis2` always turns on the profile 7 to 8.1 conversion. Nothing composes the EL outside FEL there, and a raw profile 7 RPU was composed against a missing layer (green picture).

Results on the onn with the module's current settings, Grinch P7 FEL, refresh rate "on start/stop", LLDV to a non-DV display and display-led DV:

- "MediaCodec: Fire TV hardware FEL active", `dvhe` decoder, composer in FEL mode, output switches to 2160p23.976.
- At 23.976 Hz: 0 lost frames in 60 s plays after startup, every base-layer frame paired, 0 frames without EL; 5 minutes over SMB lost only a few frames at startup. Seeks cost about 3-5 frames.
- With the offset at 1 ms (older module), the guard keeps 2160p60 with 0 lost frames.
- With FEL unavailable (module not loaded), the same file switches to 2160p23.976 as before and plays as 8.1.
- Your FEL metadata test clip (single-track dual-layer MP4): every frame paired, 0 without EL.
- The pinwheel "All Layers" clip stalls Kodi ("the EL picture order differs from the base layer"), as your README says for that clip.

Not included: Blu-ray ISO/BDMV with the EL in PID 0x1015 still plays as HDR10 (the demuxer drops that PID).
