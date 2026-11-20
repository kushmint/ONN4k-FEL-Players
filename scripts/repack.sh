#!/usr/bin/env bash
# Rebuild VLC FEL for the onn from signde's release APK: swaps in our libdvfelplay.so.
# (Kodi FEL is built from source: scripts/build_kodi.sh.)
# The library comes from the kernel project's build (build_player.sh builds
# vlc-fel-android/libdvfelplay from this folder).
set -euo pipefail
N=$(cd "$(dirname "$0")/.." && pwd)
PORT=${PORT:-$N/../onn-dv-fel-port}
BT=$(ls -d "$PORT"/player/sdk/build-tools/* | sort -V | tail -1)
TC=$(ls -d "$HOME"/android-ndk/android-ndk-r28c)/toolchains/llvm/prebuilt/linux-x86_64/bin
L=lib/armeabi-v7a
LIB=${LIB:-$PORT/player/build/cmake/libdvfelplay.so}
W=$(mktemp -d); trap 'rm -rf "$W"' EXIT
mkdir -p "$W/$L"
"$TC/llvm-strip" --strip-unneeded -o "$W/$L/libdvfelplay.so" "$LIB"

sign() { # unsigned-apk out-apk
  "$BT/zipalign" -f -p 4 "$1" "$W/aligned.apk"
  "$BT/apksigner" sign --ks "$N/debug.keystore" --ks-pass pass:android --key-pass pass:android \
    --out "$2" "$W/aligned.apk"
  "$BT/apksigner" verify "$2" && echo "built $2"
}

for what in "${@:-vlc}"; do
  case $what in
    vlc)
      python3 -I "$N/scripts/repack.py" "$N/apks/signde/VLC-FEL-Cube3-v0.1.0-experimental.apk" \
        "$W/vlc.apk" "$L/libdvfelplay.so=$W/$L/libdvfelplay.so"
      sign "$W/vlc.apk" "$N/apks/onn/VLC-onn.apk";;
    *) echo "usage: $0 [vlc]"; exit 2;;
  esac
done
