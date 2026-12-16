#!/usr/bin/env bash
# Boot, install, let the game settle, press GOLD in the panel, then drive the other three commands
# through the same bridge. Every command now reports the resulting value in its own log line.
set -u
SHOT=/tmp/shots
mkdir -p "$SHOT"
BT="$ANDROID_HOME/build-tools/36.0.0"
AS="$BT/apksigner"
KS=/tmp/ci.jks
ADM=/sdcard/Android/data/com.ziipin.parkour/files/admin.txt
keytool -genkeypair -keystore $KS -storepass ci123456 -keypass ci123456 -alias ci \
  -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=ci" >/dev/null 2>&1
for f in com.ziipin.parkour.apk config.arm64_v8a.apk baseAssetPack.apk battleSceneAssetPack.apk; do
  "$AS" sign --ks $KS --ks-pass pass:ci123456 --key-pass pass:ci123456 \
    --in /tmp/app/x/$f --out /tmp/app/x/s_$f && mv /tmp/app/x/s_$f /tmp/app/x/$f || echo "SIGN FAILED $f"
done
adb uninstall com.ziipin.parkour || true
adb shell rm -rf /sdcard/Android/data/com.ziipin.parkour || true
adb install-multiple -r -t /tmp/app/x/com.ziipin.parkour.apk /tmp/app/x/config.arm64_v8a.apk \
  /tmp/app/x/baseAssetPack.apk /tmp/app/x/battleSceneAssetPack.apk
adb shell appops set com.ziipin.parkour SYSTEM_ALERT_WINDOW allow || true
adb shell settings put system accelerometer_rotation 0 || true
adb shell settings put system user_rotation 1 || true
adb logcat -c || true
adb shell monkey -p com.ziipin.parkour -c android.intent.category.LAUNCHER 1 > "$SHOT/launch.txt" 2>&1 || true
# wait until the game has actually written its save (or 12 minutes pass), then start looking
for i in $(seq 1 48); do
  if adb shell "test -f /sdcard/Android/data/com.ziipin.parkour/files/sahara_offline_save.json" ; then
    echo "save appeared after $((i*15))s"
    break
  fi
  sleep 15
done
sleep 10
adb exec-out screencap -p > "$SHOT/20_screen.png" || true
adb shell input tap 511 191 || true
sleep 3
adb exec-out screencap -p > "$SHOT/21_hub.png" || true
adb shell input tap 20 130 || true
sleep 4
adb exec-out screencap -p > "$SHOT/30_menu_open.png" || true
# the immersive-mode notice covers the middle of the panel; press its own Got it button
adb shell input tap 511 191 || true
sleep 3
adb exec-out screencap -p > "$SHOT/31_menu_clean.png" || true
# GOLD +1000, first row under RESOURCES
adb shell input tap 250 116 || true
sleep 5
adb exec-out screencap -p > "$SHOT/40_after_gold.png" || true
# scroll the panel down so the PLAYER and PROGRESS rows can be seen and pinned
adb shell input swipe 145 250 145 110 400 || true
sleep 3
adb exec-out screencap -p > "$SHOT/50_scrolled.png" || true
# the same bridge, driven directly, for level, checkpoint and weapon
adb shell "echo lvl 99 > $ADM" || true
sleep 4
adb shell "echo cp 010101 3 > $ADM" || true
sleep 4
adb shell "echo weapon 10101 5 1 > $ADM" || true
sleep 4
adb exec-out screencap -p > "$SHOT/60_after_all.png" || true
adb shell "cat /sdcard/Android/data/com.ziipin.parkour/files/admin_report.txt" > "$SHOT/admin_report.txt" 2>&1 || true
adb shell "cat /sdcard/Android/data/com.ziipin.parkour/files/offline_log.txt" > "$SHOT/offline_log.txt" 2>&1 || true
adb shell "ls -l /sdcard/Android/data/com.ziipin.parkour/files/" > "$SHOT/files.txt" 2>&1 || true
adb shell "cat /sdcard/Android/data/com.ziipin.parkour/files/sahara_offline_save.json" | head -c 1200 > "$SHOT/save_head.txt" || true
# the seed save is the point of this run: photograph the map and the top bar
sleep 10
adb shell "cat /sdcard/Android/data/com.ziipin.parkour/files/admin_report.txt" > "$SHOT/admin_report.txt" 2>&1 || true
adb logcat -d | grep -a "const: " > "$SHOT/consts.txt" || true
adb logcat -d | grep -a "bridge:" > "$SHOT/bridge.txt" || true
adb logcat -d | grep -a "Mod_menu" > "$SHOT/modmenu.txt" || true
adb logcat -d > "$SHOT/logcat.txt" || true
