#!/usr/bin/env bash
set -x
mkdir -p /tmp/shots
adb shell settings put global window_animation_scale 0 || true
adb shell wm size 1080x1920 || true
if [ "$TEST_MODE" = "xapk" ]; then
  adb install-multiple -r -t /tmp/app/x/com.ziipin.parkour.apk /tmp/app/x/config.arm64_v8a.apk /tmp/app/x/baseAssetPack.apk /tmp/app/x/battleSceneAssetPack.apk
else
  adb install -r -t "/tmp/app/$TEST_FILE"
fi
adb shell pm list packages | grep ziipin || true
adb logcat -c || true
adb shell monkey -p com.ziipin.parkour -c android.intent.category.LAUNCHER 1 || adb shell am start -n com.ziipin.parkour/com.ziipin.parkour.MainActivity
sleep 30
adb exec-out screencap -p > /tmp/shots/01_30s.png || true
sleep 30
adb exec-out screencap -p > /tmp/shots/02_60s.png || true
sleep 60
adb exec-out screencap -p > /tmp/shots/03_120s.png || true
adb shell input tap 540 1700 || true
sleep 20
adb exec-out screencap -p > /tmp/shots/04_140s_tap.png || true
sleep 40
adb exec-out screencap -p > /tmp/shots/05_180s.png || true
adb shell input tap 540 1400 || true
sleep 20
adb exec-out screencap -p > /tmp/shots/06_200s_tap.png || true
sleep 40
adb exec-out screencap -p > /tmp/shots/07_240s.png || true
adb logcat -d > /tmp/shots/logcat.txt || true
adb shell dumpsys activity activities > /tmp/shots/activities.txt || true
adb shell ls /sdcard/Android/data/com.ziipin.parkour/files/ > /tmp/shots/files.txt 2>&1 || true
ls -l /tmp/shots
exit 0
