#!/system/bin/sh
# One play of a FEL clip in a real player (VLC FEL or Kodi FEL), run as root on the box.
# Usage: player_play_device.sh <vlc|kodi> <clip path> <label> [capture second]
# Saves to /sdcard/players/<label>: dvfel stats and regs at 15 s and at the capture second,
# 6 VDIN captures at the capture second, logcat and dmesg.
# Run it in the foreground of an adb shell (su): under nohup or with its output redirected to /sdcard,
# `am` and `input` fail with "Failed transaction".
P=$1; CLIP=$2; L=$3; AT=${4:-84}
DBG=/sys/kernel/debug/dvfel; VC=/sys/class/video_composer
vc() { for f in receive_count receive_new_count drop_cnt total_get_count total_put_count; do echo "$f $(cat $VC/$f)"; done; echo "fps_info $(cat /sys/class/video/fps_info)"; echo "mode $(cat /sys/class/display/mode)"; }
 O=/sdcard/players/$L; rm -rf $O; mkdir -p $O /data/temp
case $P in
  vlc)  PKG=org.videolan.vlc.fel; CMP=$PKG/org.videolan.vlc.gui.video.VideoPlayerActivity;;
  kodi) PKG=org.xbmc.kodi.fel; CMP=;;
  pkg:*) PKG=${P#pkg:}; CMP=;;   # any other player: pkg:<package name> (VIEW intent)
  *) echo "usage: $0 <vlc|kodi|pkg:name> <clip> <label> [capture second]"; exit 2;;
esac
input keyevent KEYCODE_WAKEUP; am force-stop org.dvfel.dvfptest; am force-stop org.videolan.vlc.fel; am force-stop org.xbmc.kodi.fel; sleep 3
logcat -c; dmesg -c >/dev/null
if [ -n "$CMP" ]; then am start -n $CMP -a android.intent.action.VIEW -d "file://$CLIP" -t video/x-matroska >/dev/null
else am start -a android.intent.action.VIEW -d "file://$CLIP" -t video/x-matroska -p $PKG >/dev/null; fi
T0=$(cut -d. -f1 /proc/uptime)
# TRACE=1: video_composer and dvfel counters once a second (trace.txt)
if [ -n "$TRACE" ]; then (while [ $(( $(cut -d. -f1 /proc/uptime) - T0 )) -lt $AT ]; do echo "$(cut -d' ' -f1 /proc/uptime) $(cat /sys/class/display/mode) $(cat $VC/drop_cnt) | $(grep -E '^el in' $DBG/stats) | $(grep -E '^bl paired' $DBG/stats)" >> $O/trace.txt; sleep 1; done) & fi
# EARLY=n: captures back to back over the first seconds, to see the picture before the EL arrives
if [ -n "$EARLY" ]; then n=0; cd /data/temp; while [ $n -lt $EARLY ]; do n=$((n+1)); /vendor/bin/screencatch -m -t 1 -p /data/temp 0 0 3840 2160 960 540 >/dev/null 2>&1; mv /data/temp/1.bmp $O/early$n.bmp; echo "early$n $(cut -d' ' -f1 /proc/uptime)" >> $O/early_times.txt; done; fi
# DV=s: at second s, 2 s of DV wait/toggle logs (debug_dolby 8) and video_composer logs (print_flag) -> dvwin.txt
if [ -n "$DV" ]; then (sleep $((DV - ($(cut -d. -f1 /proc/uptime) - T0))); P1=/sys/module/aml_media/parameters/debug_dolby; dmesg -c >/dev/null; echo 8 > $P1; echo 0xff > $VC/print_flag; sleep 2; echo 0 > $VC/print_flag; echo 0 > $P1; dmesg -c > $O/dvwin.txt) & fi
sleep $((15 - ($(cut -d. -f1 /proc/uptime) - T0))); cat $DBG/stats > $O/stats_t15.txt; cat $DBG/regs > $O/regs_t15.txt; vc > $O/vc_t15.txt
# SEEK=n: n forward seeks (DPAD right) 5 s apart from 20 s
if [ -n "$SEEK" ]; then sleep 5; n=0; while [ $n -lt $SEEK ]; do n=$((n+1)); input keyevent KEYCODE_DPAD_RIGHT; echo "seek$n $(cut -d' ' -f1 /proc/uptime)" >> $O/seeks.txt; sleep 5; done; fi
r=$((AT - ($(cut -d. -f1 /proc/uptime) - T0))); [ $r -gt 0 ] && sleep $r; cat $DBG/stats > $O/stats_t$AT.txt; cat $DBG/regs > $O/regs_t$AT.txt; vc > $O/vc_t$AT.txt
n=0; while [ $n -lt 6 ]; do n=$((n+1)); cd /data/temp; /vendor/bin/screencatch -m -t 1 -p /data/temp 0 0 3840 2160 960 540 >/dev/null 2>&1; mv /data/temp/1.bmp $O/cap$n.bmp; done
logcat -d > $O/logcat.txt; dmesg > $O/dmesg.txt
am force-stop $PKG; sleep 2; cat $DBG/stats > $O/stats_after.txt
echo "$P $L done t=$(( $(cut -d. -f1 /proc/uptime) - T0 ))s"
