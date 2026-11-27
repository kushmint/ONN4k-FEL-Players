# libdvfelplay: onn 4K Pro (2nd gen, S7D) hardware-composer support

This adds the onn 4K Pro (2nd gen, Amlogic S905X5M / S7D, Android TV 14) to the hardware-composer path. The S7D Dolby Vision core composes the FEL the same way as on the Cube 3. The kernel side is a separate S7D port of `dvfel` (same ioctl API, `/dev/dvfel`), loaded by its own Magisk module.

Changes (libdvfelplay only):

- **Board `s7d` uses the hardware composer.** It is added next to `sc2` and `gazelle` in `UsesHardwareComposer()`.
- **EL decoder `c2.amlogic.hevc.decoder` on `s7d`.** The onn has no OMX `awesome` decoder, only Codec2.
- **No module installer on `s7d`.** As on Gazelle, the module is loaded by its Magisk module, so `dvfp_module_install` only checks that it's usable. The message is no longer Gazelle-specific.
- **The EL takes its committed time before `DVFEL_IOC_SC2_EL_QUEUE`.** The S7D Codec2 decoder returns rounded output times (`8257999` for `8258000`). With an exact lookup the RPU CRC was missing and the kernel's exact time pairing failed for those frames. `Sc2Queue` now uses `FindPts` (the existing 1 ms tolerance) and queues the EL with the matched committed time. This does nothing on decoders that return exact times.
- **EL buffers on `s7d`: 2 reader images, 7 buffers** (defaults of `debug.dvfp.sc2_images` / `debug.dvfp.sc2_buffers`; Gazelle keeps 1 / 6). The display holds each EL for about two frame periods (on screen, then until the next frame replaces it), 83 ms at 24 Hz. With 1 image / 6 buffers the EL decoder only got about one frame ahead, and at 24 Hz frames went out without their EL (green flashes in LLDV). 7 buffers with 1 image stalls the decoder (no buffer to decode into), so both change together. `debug.dvfp.sc2_buffers` accepts up to 11 (was capped at 7): the onn dvfel module sets 11 at boot together with `vendor.media.c2.vdec.margin=12` (more decoder output buffers), which keeps the EL well ahead at 24 Hz. The default stays 7, since 11 without the larger margin lets the EL decoder reuse buffers still on display.

Tested on the onn 4K Pro (firmware 15016191), your VLC FEL v0.1.0 APK with only `libdvfelplay.so` replaced and debug-signed, LLDV output (DV as HDR10, 4:2:2 12-bit) to a non-DV display:

- `DV FEL All Layers Test` clip: "Profile 7 (FEL), FEL composition". The EL letterbox edges are in the VDIN captures (edge score 2.4–3.0, about 0.2 without FEL), matching the module's own test player.
- Grinch P7 FEL clip at 60 Hz: composer in FEL mode, every base-layer frame paired, no frame loss outside seeks; seeks recover with FEL.
- Same clip with the output forced to 2160p24: 716 of 716 frames paired over 30 s, about 10 frames lost in that time (with 1 image / 6 buffers: about 70 unpaired frames per 30 s).
- Plays started straight after a killed play also get FEL (that needed a fix on the kernel side, not here).

Not tested: display-led DV output with VLC (the module's own test player has FEL in display-led mode).
