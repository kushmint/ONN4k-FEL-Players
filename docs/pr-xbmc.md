# Kodi FEL: onn 4K Pro (2nd gen, S7D) support (draft)

Kodi FEL needs four changes to use the FEL hardware path on the onn 4K Pro (`jarvis2`, board `s7d`), together with the libdvfelplay change in vlc-fel-android:

1. **`Splash.java.in`**: accept `jarvis2` / manufacturer `onn` as well as the Cube 3.
2. **FEL device check**: `CJNIBuild::DEVICE == "gazelle"` also accepts `"jarvis2"`.
3. **Display without DV (LLDV)**: the onn module can send FEL as low-latency DV signalled as HDR10 (4:2:2 12-bit) to displays without DV. Android then reports only HDR10/HLG, so `displaySupportsDovi` is false and profile 7 never reaches the FEL path. On `jarvis2`, a profile 7 stream with `CAndroidFEL::IsAvailable()` takes the DV decoder path anyway.
4. **Decoder choice**: in FEL mode no profile is set, so Kodi takes the first `video/dolby-vision` decoder. On the onn that is `c2.amlogic.dolby-vision.dav1.decoder` (AV1), and the base layer never reaches the DV pairing. On `jarvis2`, FEL mode asks for `DolbyVisionProfileDvheSt`, which selects `c2.amlogic.dolby-vision.dvhe.decoder`. All four changes leave Gazelle behaviour unchanged.

Test build (your v22.0-RC2-experimental.2 APK, `libkodi.so` and `classes.dex` patched to the same effect, debug-signed) on the onn, LLDV to a non-DV display:

- "MediaCodec: Fire TV hardware FEL active", `dvhe` decoder, composer in FEL mode.
- With the kernel's EL wait on (`wait_el=1`, as in your Fire TV module): about 85% of base-layer frames paired. Hundreds of EL frames arrived too late and were dropped. Kodi also shows fewer base-layer frames than real time. VLC on the same box pairs about 99.6%.
- The woman/pinwheel clip stalls Kodi ("the EL picture order differs from the base layer"), as your README notes for that clip.

So Kodi needs more work on the onn's EL timing before this is more than experimental.
