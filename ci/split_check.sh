#!/usr/bin/env bash
# Does a base-only update over a split install keep the splits? Answer with pm state, before and after.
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
dump() {
  echo "--- pm path"
  adb shell pm path com.ziipin.parkour
  echo "--- dumpsys"
  adb shell dumpsys package com.ziipin.parkour | grep -aE "versionCode|codePath|splits=\[|splitNames|isSplitRequired|primaryCpuAbi|flags=\[" | head -20
  echo "--- data dir"
  adb shell "ls -l /data/app/~~*/com.ziipin.parkour-*/ 2>/dev/null | head -20"
}
echo "===== INSTALL ALL FOUR"
adb install-multiple -r -t /tmp/app/x/com.ziipin.parkour.apk /tmp/app/x/config.arm64_v8a.apk \
  /tmp/app/x/baseAssetPack.apk /tmp/app/x/battleSceneAssetPack.apk
echo "exit=$?"
echo "===== STATE A (all four installed)"
dump
echo "===== BASE ONLY UPDATE (same versionCode, same key)"
adb install -r -t /tmp/app/x/com.ziipin.parkour.apk
echo "exit=$?"
echo "===== STATE B (after base-only update)"
dump
adb shell dumpsys package com.ziipin.parkour > "$SHOT/dumpsys.txt" 2>&1 || true
adb shell pm path com.ziipin.parkour > "$SHOT/paths.txt" 2>&1 || true
adb shell appops set com.ziipin.parkour SYSTEM_ALERT_WINDOW allow || true
adb logcat -c || true
adb shell monkey -p com.ziipin.parkour -c android.intent.category.LAUNCHER 1 > "$SHOT/launch.txt" 2>&1 || true
sleep 70
adb exec-out screencap -p > "$SHOT/after_update.png" || true
adb logcat -d > "$SHOT/logcat.txt" 2>&1 || true
echo "===== LOG (libmain / sahara / Unity)"
grep -a "libmain\|sahara\|Unity\|FATAL" "$SHOT/logcat.txt" | tail -40
