# Kodi FEL: onn 4K Pro (2nd gen, S7D) support

Kodi FEL needs five changes to use the FEL hardware path on the onn 4K Pro (`jarvis2`, board `s7d`), together with the libdvfelplay change in vlc-fel-android:

1. **`Splash.java.in`**: accept `jarvis2` / manufacturer `onn` as well as the Cube 3.
2. **FEL device check**: `CJNIBuild::DEVICE == "gazelle"` also accepts `"jarvis2"`.
3. **Display without DV (LLDV)**: the onn module can send FEL as low-latency DV signalled as HDR10 (4:2:2 12-bit) to displays without DV. Android then reports only HDR10/HLG, so `displaySupportsDovi` is false and profile 7 never reaches the FEL path. On `jarvis2`, a profile 7 stream with `CAndroidFEL::IsAvailable()` takes the DV decoder path anyway.
4. **Decoder choice**: in FEL mode no profile is set, so Kodi takes the first `video/dolby-vision` decoder. On the onn that is `c2.amlogic.dolby-vision.dav1.decoder` (AV1), and the base layer never reaches the DV pairing. On `jarvis2`, FEL mode asks for `DolbyVisionProfileDvheSt`, which selects `c2.amlogic.dolby-vision.dvhe.decoder`.
5. **Refresh rate fallback**: on `jarvis2`, Kodi switches to 23.976/24 Hz for hardware FEL only when `debug.sf.early_gl_phase_offset_ns` is at least 4 ms (`CAndroidFEL::RefreshRateSwitchSafe()`, header-only). Otherwise it keeps the current rate while FEL is active: `VideoPlayer::OpenVideoStream` leaves a profile 7 stream with an EL to the render manager, and `CRenderManager::UpdateResolution` skips the switch when the FEL status is "FEL decoder active"; if FEL doesn't start, the switch happens there as usual.
6. **Single-layer DV on the onn**: profile 8 on `jarvis2` (with `CAndroidFEL::IsAvailable()`, render surface, no crypto) also takes the `dvhe` decoder path on displays without DV, like profile 7. Before, Kodi sent it to `c2.amlogic.hevc.decoder` as HDR10 (the box's HDR badge showed HDR10); with this the box outputs Dolby Vision (badge "DOVI"). Profile 5 already took the DV path.
7. **FEL fallback converts to 8.1 on the onn**: when FEL can't start for a profile 7 stream ("FEL unavailable for this stream; using Kodi DV path"), `jarvis2` always enables the profile 7 to 8.1 conversion. Nothing composes the EL outside FEL there, and a raw profile 7 RPU was composed against a missing layer (green picture).
   Reason: on Android 14, SurfaceFlinger skips a vsync when the previous present fence hasn't signalled by the time it wakes up and HWC reported a miss. At 23.976/24 Hz every vsync carries a new frame, so a skipped vsync makes two buffers due at the next one and SurfaceFlinger drops the older. Kodi's GUI SurfaceView is GPU (CLIENT) composed, which puts SurfaceFlinger in its "early GL" vsync config. The onn firmware sets that offset to 1 ms (`debug.sf.early_gl_phase_offset_ns=1000000`), while the Dolby Vision path signals the present fence 2-5 ms after the vsync. Result: about a third of the frames lost (perfetto: `PrevFramePending` on 46 of 135 SurfaceFlinger wakes in 6 s). VLC has no CLIENT layer and gets the normal 4 ms offset, and at 60 Hz 24p frames are 2-3 vsyncs apart, so neither showed it. The onn dvfel Magisk module (2026.11.20.15 and later) sets the offset to 4 ms (the firmware's own normal SurfaceFlinger offset) at boot; with an older module Kodi stays at 60 Hz as in the earlier version of this patch.

All five leave Gazelle behaviour unchanged.

Results on the onn, LLDV to a non-DV display, Grinch P7 FEL, refresh-rate setting "on start/stop", early-GL offset 4 ms:

- "MediaCodec: Fire TV hardware FEL active", `dvhe` decoder, composer in FEL mode, output switches to 2160p24 (23.976).
- At 24 Hz: 0.13-0.16 frames lost per second (was 7-10 with the firmware's 1 ms), every base-layer frame paired, 0 frames without EL; about 4-5 frames per seek.
- With the offset at 1 ms (older module), the guard keeps 2160p60: 0 frames lost.
- With FEL off (module not accessible), the same file still switches to 2160p24 as before.
- The woman/pinwheel clip stalls Kodi ("the EL picture order differs from the base layer"), as your README notes for that clip.
