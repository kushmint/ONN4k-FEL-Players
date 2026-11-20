# Kodi FEL: onn 4K Pro (2nd gen, S7D) support

Kodi FEL needs five changes to use the FEL hardware path on the onn 4K Pro (`jarvis2`, board `s7d`), together with the libdvfelplay change in vlc-fel-android:

1. **`Splash.java.in`**: accept `jarvis2` / manufacturer `onn` as well as the Cube 3.
2. **FEL device check**: `CJNIBuild::DEVICE == "gazelle"` also accepts `"jarvis2"`.
3. **Display without DV (LLDV)**: the onn module can send FEL as low-latency DV signalled as HDR10 (4:2:2 12-bit) to displays without DV. Android then reports only HDR10/HLG, so `displaySupportsDovi` is false and profile 7 never reaches the FEL path. On `jarvis2`, a profile 7 stream with `CAndroidFEL::IsAvailable()` takes the DV decoder path anyway.
4. **Decoder choice**: in FEL mode no profile is set, so Kodi takes the first `video/dolby-vision` decoder. On the onn that is `c2.amlogic.dolby-vision.dav1.decoder` (AV1), and the base layer never reaches the DV pairing. On `jarvis2`, FEL mode asks for `DolbyVisionProfileDvheSt`, which selects `c2.amlogic.dolby-vision.dvhe.decoder`.
5. **Refresh rate**: on `jarvis2`, while hardware FEL is active, Kodi keeps the current refresh rate instead of switching to 23.976/24 Hz. `VideoPlayer::OpenVideoStream` leaves a profile 7 stream with an EL to the render manager, and `CRenderManager::UpdateResolution` skips the switch when the FEL status is "FEL decoder active"; if FEL doesn't start, the switch happens there as usual. Reason: with hardware FEL at a 24 Hz output, about a third of Kodi's frames never reach `video_composer` on the onn (frame-index gaps at its input; SurfaceFlinger presents them and Codec2 logs "no present fence"). It doesn't happen with FEL off, at 60 Hz, or with VLC or a native test player at 24 Hz, and Kodi's own render timing is even (lead, queue depth, phase and GUI dirty regions made no difference). `debug.kodi.fel_refresh=1` restores the switch for testing.

All five leave Gazelle behaviour unchanged.

Results on the onn, LLDV to a non-DV display, Grinch P7 FEL, refresh-rate setting "on start/stop":

- "MediaCodec: Fire TV hardware FEL active", `dvhe` decoder, composer in FEL mode, output stays at 2160p60.
- 30 s with two seeks: every base-layer frame paired, 0 frames without EL, no frame loss outside the seeks (about 3 frames per seek).
- With FEL off (module not accessible), the same file still switches to 2160p24 as before.
- The woman/pinwheel clip stalls Kodi ("the EL picture order differs from the base layer"), as your README notes for that clip.
