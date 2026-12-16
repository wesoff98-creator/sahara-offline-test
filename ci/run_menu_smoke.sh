#!/usr/bin/env bash
# Get the game to write its OWN save file, then pull it. No seed anywhere in this run.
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
# wait for the game's own Lua to be ready, up to twelve minutes
for i in $(seq 1 48); do
  if adb logcat -d | grep -q "handlers ready"; then
    echo "lua ready after $((i*15))s"
    break
  fi
  sleep 15
done
adb exec-out screencap -p > "$SHOT/20_game.png" || true
# ask it for one prop, which makes it write its save, then for a save
adb shell "echo prop 1 1000 > $ADM" || true
sleep 20
adb shell "echo save > $ADM" || true
sleep 20
adb exec-out screencap -p > "$SHOT/30_after.png" || true
adb shell "ls -l /sdcard/Android/data/com.ziipin.parkour/files/" > "$SHOT/files.txt" 2>&1 || true
adb shell "find /sdcard/Android/data/com.ziipin.parkour -name '*save*' -o -name '*.json'" > "$SHOT/found.txt" 2>&1 || true
adb shell "cat $SAV" > "$SHOT/game_save.json" 2>&1 || true
adb shell "cat /sdcard/Android/data/com.ziipin.parkour/files/sahara_save.txt" > "$SHOT/sahara_save.txt" 2>&1 || true
adb logcat -d | grep -a "bridge:" > "$SHOT/bridge.txt" || true
adb logcat -d | grep -a "\[sahara\]" | tail -40 > "$SHOT/sahara.txt" || true
adb logcat -d > "$SHOT/logcat.txt" || true
