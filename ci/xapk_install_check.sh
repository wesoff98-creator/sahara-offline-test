#!/usr/bin/env bash
# Install the shipped XAPK exactly as it is - no re-signing - and prove it lands.
set -u
SHOT=/tmp/shots
mkdir -p "$SHOT"
cd /tmp/app/x
adb install-multiple -r -t com.ziipin.parkour.apk config.arm64_v8a.apk baseAssetPack.apk battleSceneAssetPack.apk 2>&1 | tee "$SHOT/install.txt"
echo "install_exit=$?"
echo "--- pm path"
adb shell pm path com.ziipin.parkour | tee -a "$SHOT/install.txt"
echo "--- splits"
adb shell dumpsys package com.ziipin.parkour | grep -aE "versionCode=|splits=\[|primaryCpuAbi=" | tee -a "$SHOT/install.txt"
adb shell appops set com.ziipin.parkour SYSTEM_ALERT_WINDOW allow || true
adb shell settings put system accelerometer_rotation 0 || true
adb shell settings put system user_rotation 1 || true
adb logcat -c || true
adb shell monkey -p com.ziipin.parkour -c android.intent.category.LAUNCHER 1 > "$SHOT/launch.txt" 2>&1 || true
for i in $(seq 1 40); do
  if adb logcat -d | grep -q "handlers ready"; then echo "lua ready after $((i*15))s"; break; fi
  sleep 15
done
sleep 15
adb exec-out screencap -p > "$SHOT/after.png" || true
adb logcat -d > "$SHOT/logcat.txt" 2>&1 || true
echo "--- game lines"
grep -a "libmain\|Failed to load\|MAIN SCENE LOADED\|driver 1:\|bridge:" "$SHOT/logcat.txt" | tail -15
