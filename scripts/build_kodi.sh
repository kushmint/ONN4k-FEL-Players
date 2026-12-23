#!/usr/bin/env bash
# Build Kodi FEL for the onn 4K Pro from signde/xbmc (branch Piers) with patches/onn-kodi.patch.
# Needs ~40 GB on an exec-capable filesystem (ext4; not NTFS), Java 17, the Android NDK r28c,
# host tools for Kodi's depends (autoconf, automake, libtool, gperf, yapp, zip, cmake, ...).
#
#   W=<work dir> NDK=<android-ndk-r28c> LIBDVFELPLAY=<libdvfelplay.so> KEYSTORE=<file> \
#     [KEY_ALIAS=debug] [KEY_PASS=android] [JOBS=8] scripts/build_kodi.sh
#
# The first run builds the SDK, Kodi's dependencies and Kodi (about 2 h with 14 jobs);
# later runs only rebuild what changed. Output: $W/Kodi-onn.apk
set -euo pipefail
N=$(cd "$(dirname "$0")/.." && pwd)
: "${W:?work directory}" "${NDK:?NDK r28c directory}" "${LIBDVFELPLAY:?libdvfelplay.so}" "${KEYSTORE:?keystore}"
KEY_ALIAS=${KEY_ALIAS:-debug}; KEY_PASS=${KEY_PASS:-android}; JOBS=${JOBS:-8}
export JAVA_HOME=${JAVA_HOME:-/usr/lib/jvm/java-17-openjdk}
export ANDROID_HOME=$W/sdk GRADLE_USER_HOME=$W/gradle
export KODI_ANDROID_STORE_FILE=$KEYSTORE KODI_ANDROID_KEY_ALIAS=$KEY_ALIAS
export KODI_ANDROID_STORE_PASSWORD=$KEY_PASS KODI_ANDROID_KEY_PASSWORD=$KEY_PASS
export PATH=$PATH:/usr/bin/vendor_perl   # yapp on Arch
mkdir -p "$W"/{downloads,tarballs,fel-prefix/lib,fel-prefix/include}

# Android SDK (Google command line tools, checksum as in signde's build.sh)
if [ ! -x "$W/sdk/cmdline-tools/latest/bin/sdkmanager" ]; then
  curl -sfL --retry 3 -o "$W/downloads/android-cli.zip" \
    https://dl.google.com/android/repository/commandlinetools-linux-16111833_latest.zip
  printf '%s  %s\n' e025545c62a8e64c7559119566a569fb1dec5f60 "$W/downloads/android-cli.zip" | sha1sum -c -
  mkdir -p "$W/sdk/cmdline-tools"
  unzip -q "$W/downloads/android-cli.zip" -d "$W/sdk/cmdline-tools"
  mv "$W/sdk/cmdline-tools/cmdline-tools" "$W/sdk/cmdline-tools/latest"
  "$W/sdk/cmdline-tools/latest/bin/sdkmanager" --sdk_root="$W/sdk" 'platforms;android-37.0' 'build-tools;36.0.0' platform-tools
  mkdir -p "$W/sdk/ndk" && ln -sfn "$NDK" "$W/sdk/ndk/28.2.13676358"
fi

# source + onn patch
if [ ! -d "$W/xbmc" ]; then
  git clone -q --filter=blob:none -b Piers https://github.com/signde/xbmc.git "$W/xbmc"
  git -C "$W/xbmc" apply "$N/patches/onn-kodi.patch"
fi
cp "$LIBDVFELPLAY" "$W/fel-prefix/lib/libdvfelplay.so"
cp "$N/vlc-fel-android/libdvfelplay/include/dvfelplay.h" "$W/fel-prefix/include/"
(cd "$W/xbmc" && python3 tools/firetv-fel/vendor-ppi.py)

# Kodi's dependencies
cd "$W/xbmc/tools/depends"
if [ ! -f Makefile.include ]; then
  ./bootstrap
  ./configure --host=arm-linux-androideabi --with-sdk-path="$W/sdk" --with-ndk-path="$W/sdk/ndk/28.2.13676358" \
    --with-ndk-api=26 --prefix="$W/depends" --with-tarballs="$W/tarballs"
fi
make -j"$JOBS"

# Kodi
T=$W/depends/arm-linux-androideabi-26-debug
CM=$(find "$W/depends" -path '*/bin/cmake' -type f | head -1)
A=(-DENABLE_ANDROID_DVFELPLAY=ON -DDVFELPLAY_ROOT="$W/fel-prefix" -DAPP_PACKAGE=org.xbmc.kodi.fel -DAPP_NAME=Kodi -DENABLE_SMBCLIENT=ON)
if [ ! -f "$W/kodi-build/build.ninja" ]; then
  make -C target/cmakebuildsys BUILD_DIR="$W/kodi-build" GEN=Ninja Configuration=Release CMAKE_EXTRA_ARGUMENTS="${A[*]}"
  "$CM" -S "$W/xbmc" -B "$W/kodi-build" "${A[@]}" "-DCMAKE_SHARED_LINKER_FLAGS=-L$T/lib -lgnutls -lnettle -lhogweed -lgmp"
fi
# Python records the build user's home directory: keep it out of the APK
find "$T" "$W/kodi-build" -name '_sysconfig_vars*.json' -exec sed -i "s#$HOME/.local#/data/.local#g" {} +
"$CM" --build "$W/kodi-build" --target apk -j"$JOBS"
cp "$W/xbmc/kodiapp-armeabi-v7a-release.apk" "$W/Kodi-onn.apk"
echo "built $W/Kodi-onn.apk"
