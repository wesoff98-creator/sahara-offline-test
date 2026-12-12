#!/usr/bin/env bash
set -x
mkdir -p /tmp/shots
adb shell settings put global window_animation_scale 0 || true
if [ "$TEST_MODE" = "xapk" ]; then
  adb install-multiple -r -t /tmp/app/x/com.ziipin.parkour.apk /tmp/app/x/config.arm64_v8a.apk /tmp/app/x/baseAssetPack.apk /tmp/app/x/battleSceneAssetPack.apk
else
  adb install -r -t "/tmp/app/$TEST_FILE"
fi
adb shell pm list packages | grep ziipin || true
adb logcat -c || true
adb shell monkey -p com.ziipin.parkour -c android.intent.category.LAUNCHER 1 || adb shell am start -n com.ziipin.parkour/com.ziipin.parkour.MainActivity
# screen is 1920x1080 landscape; intro skip button sits top right
sleep 25
adb exec-out screencap -p > /tmp/shots/01_25s.png || true
for i in 1 2 3 4 5 6 7 8; do
  adb shell input tap 1760 60 || true
  sleep 6
done
adb exec-out screencap -p > /tmp/shots/02_after_skip.png || true
sleep 15
adb exec-out screencap -p > /tmp/shots/03_90s.png || true
adb shell input tap 960 540 || true
sleep 10
adb exec-out screencap -p > /tmp/shots/04_100s_center.png || true
sleep 20
adb exec-out screencap -p > /tmp/shots/05_120s.png || true
adb shell input tap 960 800 || true
sleep 15
adb exec-out screencap -p > /tmp/shots/06_135s_tap.png || true
sleep 30
adb exec-out screencap -p > /tmp/shots/07_165s.png || true
sleep 30
adb exec-out screencap -p > /tmp/shots/08_195s.png || true
adb logcat -d > /tmp/shots/logcat.txt || true
adb shell dumpsys activity activities > /tmp/shots/activities.txt || true
ls -l /tmp/shots
exit 0
