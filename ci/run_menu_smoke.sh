#!/usr/bin/env bash
# Boot, install, let the game reach its map, open the menu, press GOLD then GEMS, and photograph
# the game's own counter with the panel still open. Coordinates are the emulator's 640x320 space.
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
sleep 70
adb exec-out screencap -p > "$SHOT/10_loading.png" || true
sleep 70
adb exec-out screencap -p > "$SHOT/20_map_before.png" || true
# the immersive notice sits over the game; its own Got it button
adb shell input tap 511 191 || true
sleep 3
adb exec-out screencap -p > "$SHOT/21_map_clean.png" || true
# no press at all for eight seconds: the number must sit still on its own
sleep 8
adb exec-out screencap -p > "$SHOT/22_baseline_still.png" || true
adb shell input tap 20 130 || true
sleep 4
adb exec-out screencap -p > "$SHOT/30_menu_open.png" || true
# GOLD +1000 is the first row under the RESOURCES header; one press, then let it settle
adb shell input tap 250 116 || true
sleep 8
adb exec-out screencap -p > "$SHOT/40_gold_once.png" || true
adb shell input tap 250 116 || true
sleep 8
adb exec-out screencap -p > "$SHOT/41_gold_twice.png" || true
adb logcat -d | grep -a "bridge:" > "$SHOT/bridge.txt" || true
adb logcat -d | grep -a "Mod_menu" > "$SHOT/modmenu.txt" || true
adb logcat -d > "$SHOT/logcat.txt" || true
