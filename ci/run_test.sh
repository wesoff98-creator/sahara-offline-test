#!/usr/bin/env bash
set -x
mkdir -p /tmp/shots
adb shell settings put global window_animation_scale 0 || true
adb shell wm size 1920x1080 || true
adb shell wm density 320 || true
if [ "$TEST_MODE" = "xapk" ]; then
  adb install-multiple -r -t /tmp/app/x/com.ziipin.parkour.apk /tmp/app/x/config.arm64_v8a.apk /tmp/app/x/baseAssetPack.apk /tmp/app/x/battleSceneAssetPack.apk
else
  adb install -r -t "/tmp/app/$TEST_FILE"
fi
adb logcat -c || true
adb shell monkey -p com.ziipin.parkour -c android.intent.category.LAUNCHER 1 || adb shell am start -n com.ziipin.parkour/com.ziipin.parkour.MainActivity
sleep 25
adb exec-out screencap -p > /tmp/shots/01_25s.png || true
for i in 1 2 3 4 5 6 7 8; do adb shell input tap 1830 40 || true; sleep 4; done
adb exec-out screencap -p > /tmp/shots/02_after_skip.png || true
sleep 8
adb exec-out screencap -p > /tmp/shots/03_after_skip2.png || true
adb shell input tap 960 700 || true; sleep 4; adb exec-out screencap -p > /tmp/shots/04_tap_960_700.png || true
adb shell input tap 960 600 || true; sleep 4; adb exec-out screencap -p > /tmp/shots/05_tap_960_600.png || true
adb shell input tap 960 800 || true; sleep 4; adb exec-out screencap -p > /tmp/shots/06_tap_960_800.png || true
adb shell input tap 1300 700 || true; sleep 4; adb exec-out screencap -p > /tmp/shots/07_tap_1300_700.png || true
sleep 12
adb exec-out screencap -p > /tmp/shots/08_state.png || true
adb shell input tap 1150 620 || true
sleep 10
adb exec-out screencap -p > /tmp/shots/09_confirm.png || true
sleep 25
adb exec-out screencap -p > /tmp/shots/10_late.png || true
adb logcat -d > /tmp/shots/logcat.txt || true
adb shell wm size > /tmp/shots/wmsize.txt 2>&1 || true
ls -l /tmp/shots
exit 0
