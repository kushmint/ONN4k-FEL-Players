# libdvfelplay: onn 4K Pro (2nd gen, S7D) hardware-composer support

This adds the onn 4K Pro (2nd gen, Amlogic S905X5M / S7D, Android TV 14) to the hardware-composer path. The S7D Dolby Vision core composes the FEL the same way as on the Cube 3. The kernel side is a separate S7D port of `dvfel` (same ioctl API, `/dev/dvfel`, version 2026.11.19.x), loaded by its own Magisk module.

Changes (libdvfelplay only, 3 places):

- **Board `s7d` uses the hardware composer.** It is added next to `sc2` and `gazelle` in `UsesHardwareComposer()`.
- **EL decoder `c2.amlogic.hevc.decoder` on `s7d`.** The onn has no OMX `awesome` decoder, only Codec2.
- **No module installer on `s7d`.** As on Gazelle, the module is loaded by its Magisk module, so `dvfp_module_install` only checks that it's usable. The message is no longer Gazelle-specific.
- **The EL takes its committed time before `DVFEL_IOC_SC2_EL_QUEUE`.** The S7D Codec2 decoder returns rounded output times (`8257999` for `8258000`). With an exact lookup the RPU CRC was missing and the kernel's exact time pairing failed for those frames. `Sc2Queue` now uses `FindPts` (the existing 1 ms tolerance) and queues the EL with the matched committed time. This does nothing on decoders that return exact times.

Tested on the onn 4K Pro (firmware 15016191). The test used your VLC FEL v0.1.0 APK with only `libdvfelplay.so` replaced and debug-signed. Output was LLDV (DV as HDR10, 4:2:2 12-bit) to a non-DV display:

- `DV FEL All Layers Test` clip: "Profile 7 (FEL), FEL composition". 7 of 7 plays had the EL letterbox edges in VDIN captures, matching the module's own test player.
- Grinch P7 FEL clip: composer in FEL mode, 800 of 803 base-layer frames paired, no frame loss.
- Plays started straight after a killed play (force-stop mid-playback) also get FEL. That needed a fix on the kernel side, not here.

Not tested: display-led DV output with VLC (the module's own test player has FEL in display-led mode).
