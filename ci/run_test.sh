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
sleep 25
adb exec-out screencap -p > /tmp/shots/01_25s.png || true
sleep 20
adb shell input tap 1028 107 || true
sleep 5
adb exec-out screencap -p > /tmp/shots/02_50s_skip.png || true
sleep 15
adb shell input tap 1028 107 || true
sleep 10
adb exec-out screencap -p > /tmp/shots/03_75s.png || true
adb shell input tap 540 1600 || true
sleep 15
adb exec-out screencap -p > /tmp/shots/04_90s_tap.png || true
sleep 20
adb exec-out screencap -p > /tmp/shots/05_110s.png || true
adb shell input tap 540 1500 || true
sleep 20
adb exec-out screencap -p > /tmp/shots/06_130s_tap.png || true
sleep 30
adb exec-out screencap -p > /tmp/shots/07_160s.png || true
sleep 40
adb exec-out screencap -p > /tmp/shots/08_200s.png || true
adb logcat -d > /tmp/shots/logcat.txt || true
adb shell dumpsys activity activities > /tmp/shots/activities.txt || true
ls -l /tmp/shots
exit 0
