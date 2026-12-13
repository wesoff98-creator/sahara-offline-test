#!/usr/bin/env bash
set -x
mkdir -p /tmp/shots
adb shell settings put global window_animation_scale 0 || true
adb shell settings put secure immersive_mode_confirmations confirmed || true
adb shell wm size 1920x1080 || true
adb shell wm density 320 || true
if [ "$TEST_MODE" = "xapk" ]; then
  adb install-multiple -r -t /tmp/app/x/com.ziipin.parkour.apk /tmp/app/x/config.arm64_v8a.apk /tmp/app/x/baseAssetPack.apk /tmp/app/x/battleSceneAssetPack.apk
else
  adb install -r -t "/tmp/app/$TEST_FILE"
fi
adb shell pm path com.ziipin.parkour > /tmp/shots/pm_path.txt 2>&1 || true
adb logcat -c || true
adb shell monkey -p com.ziipin.parkour -c android.intent.category.LAUNCHER 1 || adb shell am start -n com.ziipin.parkour/com.ziipin.parkour.MainActivity
sleep 25
adb exec-out screencap -p > /tmp/shots/01_25s.png || true
sleep 15
adb exec-out screencap -p > /tmp/shots/02_40s.png || true
sleep 15
adb exec-out screencap -p > /tmp/shots/03_55s.png || true
sleep 20
adb exec-out screencap -p > /tmp/shots/04_75s.png || true
sleep 25
adb exec-out screencap -p > /tmp/shots/05_100s.png || true
sleep 30
adb exec-out screencap -p > /tmp/shots/06_130s.png || true
sleep 40
adb exec-out screencap -p > /tmp/shots/07_170s.png || true
sleep 40
adb exec-out screencap -p > /tmp/shots/08_210s.png || true
adb logcat -d > /tmp/shots/logcat.txt || true
adb logcat -d | grep -a "sahara" > /tmp/shots/sahara.txt || true
grep -a "Unity   :" /tmp/shots/logcat.txt > /tmp/shots/unity.txt || true
ls -l /tmp/shots
exit 0
