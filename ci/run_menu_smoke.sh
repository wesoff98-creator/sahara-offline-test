#!/usr/bin/env bash
# Boot the emulator, install the menu APK, start it the way a finger does, and photograph the
# overlay. Nothing else: no game play, no relaunch, no taps.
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
# keep the emulator in landscape: in portrait the Pixel Launcher throws an ANR dialog over the game
adb shell settings put system accelerometer_rotation 0 || true
adb shell settings put system user_rotation 1 || true
adb logcat -c || true
adb shell monkey -p com.ziipin.parkour -c android.intent.category.LAUNCHER 1 > "$SHOT/launch.txt" 2>&1 || true
sleep 20
adb exec-out screencap -p > "$SHOT/10_after20s.png" || true
sleep 20
adb exec-out screencap -p > "$SHOT/20_after40s.png" || true
# dismiss any system dialog sitting over the game, then tap the bubble itself
adb shell input tap 893 189 || true
sleep 2
adb shell input tap 20 130 || true
sleep 4
adb exec-out screencap -p > "$SHOT/30_menu_open.png" || true
# the immersive-mode notice sits over the middle of the menu; press its own Got it button
adb shell input tap 508 194 || true
sleep 3
adb exec-out screencap -p > "$SHOT/32_menu_clean.png" || true
adb shell dumpsys window windows > "$SHOT/windows_clean.txt" 2>&1 || true
# press the first currency row in the open menu, then photograph what the game shows
adb shell input tap 60 120 || true
sleep 3
adb exec-out screencap -p > "$SHOT/40_after_row_tap.png" || true
adb logcat -d | grep -a "bridge:" > "$SHOT/bridge.txt" || true
adb logcat -d | grep -a "Mod_menu" >> "$SHOT/modmenu.txt" || true
adb shell input tap 20 130 || true
sleep 3
adb exec-out screencap -p > "$SHOT/31_menu_open2.png" || true
adb shell dumpsys window windows > "$SHOT/windows_after_tap.txt" 2>&1 || true
adb shell dumpsys window windows > "$SHOT/windows.txt" 2>&1 || true
adb logcat -d | grep -a "Mod_menu" > "$SHOT/modmenu.txt" || true
adb logcat -d | grep -a "ActivityTaskManager.*ziipin" > "$SHOT/starts.txt" || true
adb logcat -d > "$SHOT/logcat.txt" || true
