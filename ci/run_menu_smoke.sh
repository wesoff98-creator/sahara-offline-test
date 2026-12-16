#!/usr/bin/env bash
# Press GIVE ALL in the panel and photograph what the game shows afterwards.
set -u
SHOT=/tmp/shots
mkdir -p "$SHOT"
BT="$ANDROID_HOME/build-tools/36.0.0"
AS="$BT/apksigner"
KS=/tmp/ci.jks
ADM=/sdcard/Android/data/com.ziipin.parkour/files/admin.txt
SAV=/sdcard/Android/data/com.ziipin.parkour/files/sahara_offline_save.json
keytool -genkeypair -keystore $KS -storepass ci123456 -keypass ci123456 -alias ci \
  -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=ci" >/dev/null 2>&1
for f in com.ziipin.parkour.apk config.arm64_v8a.apk baseAssetPack.apk battleSceneAssetPack.apk; do
  "$AS" sign --ks $KS --ks-pass pass:ci123456 --key-pass pass:ci123456 \
    --in /tmp/app/x/$f --out /tmp/app/x/s_$f && mv /tmp/app/x/s_$f /tmp/app/x/$f || echo "SIGN FAILED $f"
done
adb install-multiple -r -t /tmp/app/x/com.ziipin.parkour.apk /tmp/app/x/config.arm64_v8a.apk \
  /tmp/app/x/baseAssetPack.apk /tmp/app/x/battleSceneAssetPack.apk
adb shell appops set com.ziipin.parkour SYSTEM_ALERT_WINDOW allow || true
adb shell settings put system accelerometer_rotation 0 || true
adb shell settings put system user_rotation 1 || true
adb logcat -c || true
adb shell monkey -p com.ziipin.parkour -c android.intent.category.LAUNCHER 1 > "$SHOT/launch.txt" 2>&1 || true
for i in $(seq 1 80); do
  if adb logcat -d | grep -q "handlers ready"; then
    echo "lua ready after $((i*15))s"
    break
  fi
  sleep 15
done
sleep 20
adb exec-out screencap -p > "$SHOT/20_before.png" || true
adb shell input tap 20 130 || true
sleep 5
adb exec-out screencap -p > "$SHOT/30_menu.png" || true
adb shell input tap 511 191 || true
sleep 3
adb exec-out screencap -p > "$SHOT/31_menu_clean.png" || true
# GIVE ALL is the first row of the panel
adb shell input tap 250 116 || true
sleep 10
adb exec-out screencap -p > "$SHOT/40_after_giveall.png" || true
adb shell "cat $SAV" > "$SHOT/game_save.json" 2>&1 || true
adb shell "ls -l /sdcard/Android/data/com.ziipin.parkour/files/" > "$SHOT/files.txt" 2>&1 || true
adb logcat -d | grep -a "bridge:" > "$SHOT/bridge.txt" || true
adb logcat -d | grep -a "Mod_menu" > "$SHOT/modmenu.txt" || true
adb logcat -d | grep -a "\[sahara\]" | tail -60 > "$SHOT/sahara.txt" || true
adb logcat -d > "$SHOT/logcat.txt" || true
