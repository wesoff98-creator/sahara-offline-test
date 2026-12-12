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
sleep 30
adb exec-out screencap -p > /tmp/shots/01_30s.png || true
adb shell input tap 1745 62 || true
sleep 5
adb exec-out screencap -p > /tmp/shots/02_skip_tap.png || true
sleep 10
adb exec-out screencap -p > /tmp/shots/03_45s.png || true
adb shell input tap 960 700 || true; sleep 4; adb exec-out screencap -p > /tmp/shots/04_tap_a.png || true
adb shell input tap 960 600 || true; sleep 4; adb exec-out screencap -p > /tmp/shots/05_tap_b.png || true
adb shell input tap 960 500 || true; sleep 4; adb exec-out screencap -p > /tmp/shots/06_tap_c.png || true
adb shell input tap 1250 650 || true; sleep 4; adb exec-out screencap -p > /tmp/shots/07_tap_d.png || true
adb shell input tap 700 650 || true; sleep 4; adb exec-out screencap -p > /tmp/shots/08_tap_e.png || true
sleep 10
adb exec-out screencap -p > /tmp/shots/09_state.png || true
adb shell input tap 1100 620 || true; sleep 8
adb exec-out screencap -p > /tmp/shots/10_confirm.png || true
sleep 20
adb exec-out screencap -p > /tmp/shots/11_late.png || true
adb logcat -d > /tmp/shots/logcat.txt || true
ls -l /tmp/shots
exit 0
