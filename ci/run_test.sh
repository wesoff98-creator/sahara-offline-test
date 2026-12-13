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
sleep 20
adb logcat -c || true
adb shell am start -W -n com.ziipin.parkour/com.ziipin.parkour.MainActivity || adb shell monkey -p com.ziipin.parkour -c android.intent.category.LAUNCHER 1
# the boot chain needs about 105 s on this emulator: login scene lands ~120 s
sleep 100
adb exec-out screencap -p > /tmp/shots/01_100s.png || true
sleep 25
adb exec-out screencap -p > /tmp/shots/02_125s_login.png || true
# guest entry line at the bottom of the login screen
adb shell input tap 940 1000 || true
sleep 6
adb exec-out screencap -p > /tmp/shots/03_after_guest.png || true
sleep 6
adb exec-out screencap -p > /tmp/shots/04_after_guest2.png || true
# consent / start dialogs usually sit centre-right
adb shell input tap 1100 700 || true
sleep 5
adb exec-out screencap -p > /tmp/shots/05_tap_a.png || true
adb shell input tap 960 640 || true
sleep 5
adb exec-out screencap -p > /tmp/shots/06_tap_b.png || true
adb shell input tap 1250 700 || true
sleep 5
adb exec-out screencap -p > /tmp/shots/07_tap_c.png || true
sleep 20
adb exec-out screencap -p > /tmp/shots/08_state.png || true
sleep 25
adb exec-out screencap -p > /tmp/shots/09_late.png || true
adb logcat -d > /tmp/shots/logcat.txt || true
adb logcat -d | grep -a "sahara" > /tmp/shots/sahara.txt || true
grep -a "Unity   :" /tmp/shots/logcat.txt > /tmp/shots/unity.txt || true
ls -l /tmp/shots
exit 0
