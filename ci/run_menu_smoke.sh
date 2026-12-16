#!/usr/bin/env bash
# Boot, install the menu APK, let the game reach its map, open the menu, press the GOLD row,
# and photograph the game's own counter to see whether the number moved.
set -u
SHOT=/tmp/shots
mkdir -p "$SHOT"
BT="$ANDROID_HOME/build-tools/36.0.0"
AS="$BT/apksigner"
KS=/tmp/ci.jks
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
# give the game time to leave the loading screen and reach the hub map
sleep 65
adb exec-out screencap -p > "$SHOT/10_map_before.png" || true
# clear whatever system dialog sits over the game, then press the bubble
adb shell input tap 893 189 || true
sleep 2
adb shell input tap 20 130 || true
sleep 4
adb exec-out screencap -p > "$SHOT/30_menu_open.png" || true
adb shell input tap 508 194 || true
sleep 3
adb exec-out screencap -p > "$SHOT/32_menu_clean.png" || true
# GOLD +1000 is now the first row of the panel
adb shell input tap 250 232 || true
sleep 4
adb exec-out screencap -p > "$SHOT/40_after_gold.png" || true
# and the gems row right under it
adb shell input tap 250 300 || true
sleep 4
adb exec-out screencap -p > "$SHOT/41_after_gems.png" || true
adb logcat -d | grep -a "bridge:" > "$SHOT/bridge.txt" || true
adb logcat -d | grep -a "Mod_menu" > "$SHOT/modmenu.txt" || true
adb logcat -d | grep -a "\[sahara\]" | tail -60 > "$SHOT/sahara.txt" || true
adb logcat -d > "$SHOT/logcat.txt" || true
