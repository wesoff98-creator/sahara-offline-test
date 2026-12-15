#!/usr/bin/env bash
# Control run: the last APK known to boot green, installed and launched the same way as
# the build under test, in the same hour on the same runner image. It only has to prove
# the machine can still boot the game and reach the main scene. Nothing else.
set -x
mkdir -p /tmp/shots
adb shell settings put global window_animation_scale 0 || true
adb shell wm size 1920x1080 || true
adb shell wm density 320 || true
KS=/tmp/ci.jks
keytool -genkeypair -keystore $KS -alias ci -storepass ci123456 -keypass ci123456 \
  -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=CI" > /tmp/keytool.log 2>&1 || cat /tmp/keytool.log
BT=$(ls -d ${ANDROID_HOME:-$ANDROID_SDK_ROOT}/build-tools/* 2>/dev/null | sort -V | tail -1)
AS=$BT/apksigner
for f in com.ziipin.parkour.apk config.arm64_v8a.apk baseAssetPack.apk battleSceneAssetPack.apk; do
  "$AS" sign --ks $KS --ks-pass pass:ci123456 --key-pass pass:ci123456 \
    --in /tmp/app/x/$f --out /tmp/app/x/s_$f && mv /tmp/app/x/s_$f /tmp/app/x/$f && echo "signed $f" || echo "SIGN FAILED $f"
done
adb install-multiple -r -t /tmp/app/x/com.ziipin.parkour.apk /tmp/app/x/config.arm64_v8a.apk /tmp/app/x/baseAssetPack.apk /tmp/app/x/battleSceneAssetPack.apk
adb shell pm path com.ziipin.parkour > /tmp/shots/pm_path.txt 2>&1 || true
sleep 20
adb logcat -c || true
adb shell am force-stop com.ziipin.parkour || true
adb shell am start -W -n com.ziipin.parkour/com.ziipin.parkour.MainActivity || adb shell monkey -p com.ziipin.parkour -c android.intent.category.LAUNCHER 1
n=0
OK=0
while [ "$n" -lt 480 ]; do
  if adb logcat -d | grep -q "MAIN SCENE LOADED"; then OK=1; break; fi
  sleep 5; n=$((n + 5))
done
adb exec-out screencap -p > /tmp/shots/control.png || true
adb logcat -d > /tmp/shots/control_logcat.txt || true
echo "CONTROL main scene loaded: $OK"
if [ "$OK" != "1" ]; then echo "CONTROL FAILED: the control apk did not reach the main scene"; exit 1; fi
echo "CONTROL GREEN"
