#!/usr/bin/env bash
set -x
mkdir -p /tmp/shots
# the device log rotates in ~15 minutes at default size, which lost the whole presync
# block from the v152 run; give it room and save a copy early as well as at the end
adb logcat -G 16M || true
adb shell settings put global window_animation_scale 0 || true
adb shell settings put secure immersive_mode_confirmations confirmed || true
adb shell wm size 1920x1080 || true
adb shell wm density 320 || true
if [ "$TEST_MODE" = "xapk" ]; then
  # the split apks all have to carry the same signer: re-sign the borrowed asset
  # packs and the freshly built base with one throwaway key generated here
  KS=/tmp/ci.jks
  keytool -genkeypair -keystore $KS -alias ci -storepass ci123456 -keypass ci123456 \
    -keyalg RSA -keysize 2048 -validity 10000 -dname "CN=CI" > /tmp/keytool.log 2>&1 || cat /tmp/keytool.log
  BT=$(ls -d ${ANDROID_HOME:-$ANDROID_SDK_ROOT}/build-tools/* 2>/dev/null | sort -V | tail -1)
  AS=$BT/apksigner
  echo "apksigner: $AS"
  for f in com.ziipin.parkour.apk config.arm64_v8a.apk baseAssetPack.apk battleSceneAssetPack.apk; do
    "$AS" sign --ks $KS --ks-pass pass:ci123456 --key-pass pass:ci123456 \
      --in /tmp/app/x/$f --out /tmp/app/x/s_$f && mv /tmp/app/x/s_$f /tmp/app/x/$f && echo "signed $f" || echo "SIGN FAILED $f"
  done
  "$AS" verify --print-certs /tmp/app/x/com.ziipin.parkour.apk | head -5
  adb install-multiple -r -t /tmp/app/x/com.ziipin.parkour.apk /tmp/app/x/config.arm64_v8a.apk /tmp/app/x/baseAssetPack.apk /tmp/app/x/battleSceneAssetPack.apk
else
  adb install -r -t "/tmp/app/$TEST_FILE"
fi
adb shell pm path com.ziipin.parkour > /tmp/shots/pm_path.txt 2>&1 || true
# v191: the floating menu needs the overlay permission granted without a human on the emulator
adb shell appops set com.ziipin.parkour SYSTEM_ALERT_WINDOW allow || true
adb logcat -c || true
adb shell dumpsys package com.ziipin.parkour | grep -A3 "android.intent.action.MAIN" > /tmp/shots/menu_launch.txt 2>&1 || true
adb shell am start -n com.ziipin.parkour/com.android.support.MainActivity >> /tmp/shots/menu_launch.txt 2>&1 || true
sleep 20
# wait on the app's own markers instead of the clock
wait_for () {
  local pattern="$1" limit="$2" n=0
  while [ "$n" -lt "$limit" ]; do
    if adb logcat -d | grep -q "$pattern"; then return 0; fi
    sleep 5; n=$((n + 5))
  done
  return 1
}

shot () { adb exec-out screencap -p > "/tmp/shots/$1" || true; }

# keep the sahara log while the buffer is still fresh
snap_log () { adb logcat -d | grep -a '\[sahara\]' > "/tmp/shots/$1" || true; }

# the emulator sometimes comes up with a wedged launcher and the app never gets to
# run a single frame. Clear the wedged launcher, then give the same apk up to three
# launches inside this one job instead of losing the whole run.
launch_app () {
  adb shell am force-stop com.ziipin.parkour || true
  adb shell am force-stop com.google.android.apps.nexuslauncher || true
  adb shell input keyevent 4 || true
  adb logcat -c || true
  adb shell monkey -p com.ziipin.parkour -c android.intent.category.LAUNCHER 1 || adb shell am start -W -n com.ziipin.parkour/com.ziipin.parkour.MainActivity
}

STARTED=0
for attempt in 1 2; do
  echo "launch attempt $attempt"
  launch_app
  if wait_for "sahara. stage 1" 150; then STARTED=1; break; fi
  echo "attempt $attempt never reached the launcher stage"
  shot "00_attempt${attempt}_fail.png"
  sleep 10
done
if [ "$STARTED" != "1" ]; then
  echo "app never started after two launches"
  adb logcat -d > /tmp/shots/logcat.txt || true
  adb logcat -d | grep -a "sahara" > /tmp/shots/sahara.txt || true
  grep -a "Unity   :" /tmp/shots/logcat.txt > /tmp/shots/unity.txt || true
  ls -l /tmp/shots
  exit 0
fi

# first snapshot the moment the app is up, while nothing has rotated yet
snap_log sahara_stage1.txt

# The fight is over before the host-side screenshots reach it: the host shot helper
# costs a second per frame and the script only gets to the battle block minutes after
# the driver has already started the fight. Capture on the device instead, once a
# second for the whole session, and pull the battle window out at the end.
adb shell rm -f /sdcard/f_*.png /sdcard/battle.mp4 /sdcard/v_*.mp4 || true
adb shell 'i=0; while [ $i -lt 14 ]; do screenrecord --size 720x480 --bit-rate 1500000 --time-limit 25 /sdcard/v_$(date +%H%M%S).mp4; i=$((i+1)); done' > /tmp/shots/record_loop.log 2>&1 &
adb shell 'i=0; while [ $i -lt 1200 ]; do screencap -p /sdcard/f_$(date +%H%M%S).png; sleep 1; done' > /dev/null 2>&1 &
CAP_LOOP_PID=$!
# fail fast on a dead emulator instead of burning 45 minutes: three minutes after
# launch the app must have produced real log lines
sleep 240
BOOT_LINES=$(adb logcat -d 2>/dev/null | grep -a -c "sahara" || true)
MAIN_SCENE=$(adb logcat -d 2>/dev/null | grep -a -c "MAIN SCENE LOADED" || true)
echo "sahara log lines after 4 min: ${BOOT_LINES}, main scene loaded: ${MAIN_SCENE}"
if [ "${BOOT_LINES:-0}" -lt 5 ] || [ "${MAIN_SCENE:-0}" -lt 1 ]; then
  # keep the evidence before failing: without this the artifact held no logs at all
  adb logcat -d > /tmp/shots/logcat.txt || true
  adb logcat -d | grep -a "sahara" > /tmp/shots/sahara.txt || true
  grep -a "Unity   :" /tmp/shots/logcat.txt > /tmp/shots/unity.txt || true
  echo "dead emulator boot"
  exit 1
fi
shot 01_stage1.png
wait_for "bundle data ready" 180 && shot 02_bundles.png
# the build may boot straight into the main scene instead of opening login
wait_for "booting straight into MainScene\|LoginScene requested" 240 && shot 03_scene.png
wait_for "MAIN SCENE LOADED\|login waiter started" 240 && shot 04_waiter.png
sleep 10; shot 05_login.png
wait_for "fast login attempt 1" 180 && shot 06_login1.png
sleep 10; shot 07_after_login1.png
wait_for "fast login attempt 3" 180 && shot 08_login3.png
sleep 12; shot 09_state.png
sleep 18; shot 10_late.png
sleep 18; shot 11_later.png
# the guest link (الزائر) sits at 966,980 on this layout; the privacy box is
# already ticked by default. tap it and watch the game's own login path run.
adb shell input tap 966 980 || true
sleep 6; shot 12_tap_guest.png
n=0
while [ "$n" -lt 120 ]; do
  if adb logcat -d | grep -q "seq step\|net send\|sahara. main"; then break; fi
  sleep 6; n=$((n + 6))
done
# step 2: open the story (chapter) panel from the position the game logged for
# its own btnStory, so the tap is read from the live scene, not guessed.
if wait_for "ui: btnStory screen" 180; then
  shot 16_main.png
  POS=$(adb logcat -d | grep -a "ui: btnStory screen" | tail -1 | sed -E 's/.*\(([-0-9.]+), ([-0-9.]+),.*/\1 \2/')
  BX=${POS%% *}; BY=${POS##* }
  if [ -n "$BX" ] && [ -n "$BY" ]; then
    TX=${BX%%.*}; TY=$(( 1080 - ${BY%%.*} ))
    echo "tapping btnStory at $TX $TY"
    adb shell input tap "$TX" "$TY" || true
  fi
  sleep 8; shot 17_chapter.png
  sleep 8; shot 18_chapter2.png
  sleep 10; shot 19_chapter3.png
fi
# step 2b: the patch opens the chapter panel itself when the tap did not, then
# starts the first unclear checkpoint. Wait on its own markers and photograph
# whatever comes up.
if wait_for "ui: chapter panel opened by script" 300; then
  sleep 6; shot 20_chapter.png
  sleep 8; shot 21_chapter2.png
fi
# the driver's own marker: the battle call has been made
if wait_for "driver .*EnterMainlineBattle ok" 300; then
  # Burst-capture the fight itself. Every frame we ever took 8s or more after the
  # battle started was already the victory screen, so the fight is over in a few
  # seconds and has never been photographed. Grab one frame per second from the
  # instant the battle scene reports in.
  for i in $(seq 1 20); do
    shot "b$(printf %02d "$i")_burst.png"
    sleep 1
  done
  shot 22_battle.png
  sleep 4; shot 23_battle2.png
  sleep 8; shot 24_battle3.png
  # the battle is won automatically; tap the victory panel to continue
  sleep 4; shot 25_victory.png
  # the continue is the BtnYes button, bottom right on this layout
  for XY in "1478 961" "1400 940" "1200 900" "960 860"; do
    adb shell input tap $XY || true
    sleep 4
  done
  sleep 6; shot 26_after_victory.png
  sleep 8; shot 27_after2.png
  for XY in "1478 961" "1400 940"; do
    adb shell input tap $XY || true
    sleep 4
  done
  sleep 8; shot 28_after3.png
fi
# v172: photograph the chapter map the moment the game's own auto-return lands
if wait_for "auto: map loaded" 150; then
  adb exec-out screencap -p > /tmp/shots/05b_menu.png || true
  adb logcat -d | grep -a "Mod_menu" > /tmp/shots/modmenu.txt || true
  adb shell dumpsys window windows | grep -i "overlay\|support" > /tmp/shots/windows.txt || true
  adb shell appops get com.ziipin.parkour SYSTEM_ALERT_WINDOW > /tmp/shots/appops.txt 2>&1 || true
  adb logcat -d | grep -a "Mod_menu\|AndroidRuntime\|FATAL\|support.Menu" > /tmp/shots/menu_log.txt || true
  sleep 2;  shot 40_map_after_victory.png
  sleep 6;  shot 41_map_later.png
  sleep 12; shot 42_map_next.png
fi
# v187: poll-driven panel. Row centres y 75, 117, 160, 203 on x=170 in the app's 1280x720
# space; page buttons next (290,252) prev (236,252); toggle (1223,31).
adb shell input tap 170 75 || true
sleep 3; shot 50_p1_row1.png
adb shell input tap 170 117 || true
sleep 3; shot 51_p1_row2.png
adb shell input tap 170 160 || true
sleep 3; shot 52_p1_row3.png
adb shell input tap 170 203 || true
sleep 3; shot 53_p1_row4.png
adb shell input tap 290 252 || true
sleep 3; shot 54_page2.png
adb shell input tap 170 75 || true
sleep 3; shot 55_p2_row1.png
adb shell input tap 290 252 || true
sleep 3; shot 56_page3.png
adb shell input tap 170 75 || true
sleep 3; shot 57_p3_row1.png
adb shell input tap 1223 31 || true
sleep 3; shot 58_hidden.png
adb shell input tap 1223 31 || true
sleep 3; shot 59_shown.png
adb logcat -d | grep -a "admin:" > /tmp/shots/admin_taps.txt || true
# v190: prove the admin bridge without the native menu yet - write the command file the menu
# will write, and check the game applies it and re-draws.
adb shell "mkdir -p /sdcard/Android/data/com.ziipin.parkour/files" || true
adb shell "printf 'cfgconst\ndump\n' > /sdcard/Android/data/com.ziipin.parkour/files/admin.txt" || true
sleep 8
adb logcat -d | grep -a "bridge:" > /tmp/shots/bridge.txt || true
shot 60_after_bridge.png
adb shell "cat /sdcard/Android/data/com.ziipin.parkour/files/admin.txt" > /tmp/shots/admin_after.txt 2>&1 || true
# v178: press the chapter map's own buttons, in the order the app logged them, and see
# whether the game opens a fight by itself. One screenshot per press.
adb logcat -d | grep -a "mapbtns:\|maptap " > /tmp/shots/mapbtns.txt || true
adb logcat -d | grep -ao "maptap [0-9]*,[0-9]*" | sed 's/maptap //' | head -8 > /tmp/shots/maptaps.txt || true
n=0
while read XY; do
  n=$((n+1))
  X=${XY%,*}; Y=${XY#*,}
  adb shell input tap "$X" "$Y" || true
  sleep 6
  shot 6${n}_maptap.png
done < /tmp/shots/maptaps.txt
adb logcat -d | grep -a "driver 1 invoked\|EnterMainlineBattle\|LoadBattle\|maptap" | tail -8 > /tmp/shots/maptap_after.txt || true
# persistence: kill the app and relaunch it, then photograph the chapter screen
# before the driver enters a battle again (it waits ~18 s after the scene loads)
adb logcat -d | grep -a "sahara" > /tmp/shots/sahara_launch1.txt || true
# v179: clear the log before the relaunch, otherwise wait_for matches the previous session's
# markers and every relaunch frame is taken during the Unity splash, which is why they were black.
adb logcat -c || true
# v178: the map hold is a test rig. It only happens when this flag file exists, and only CI
# writes it, so a build on a phone never holds the map.
adb shell "mkdir -p /sdcard/Android/data/com.ziipin.parkour/files; echo 25 > /sdcard/Android/data/com.ziipin.parkour/files/ci_hold.txt" || true
adb shell "cat /sdcard/Android/data/com.ziipin.parkour/files/ci_hold.txt" > /tmp/shots/ci_hold.txt 2>&1 || true
adb shell am force-stop com.ziipin.parkour || true
sleep 6
adb shell am start -W -n com.ziipin.parkour/com.ziipin.parkour.MainActivity || true
# the game opens a Play Games sign-in about 45 s after a fresh launch and that dialog owns
# the screen, so photograph the chapter map early and often instead of pressing back
# (back closes the game itself, which is what happened on the first attempt)
if wait_for "MAIN SCENE LOADED" 240; then
  sleep 3;  shot 31_relaunch.png
  sleep 7;  shot 32_relaunch2.png
  sleep 10; shot 33_relaunch3.png
  sleep 15; shot 34_relaunch4.png
fi
wait_for "ui: active scene now" 300 && shot 29_scene.png
sleep 5; shot 30_end.png
shot 13_tap_a.png
# a second tap in case the first landed on the divider line
adb logcat -d | grep -q "seq step" || adb shell input tap 966 978 || true
sleep 15; shot 14_end.png
sleep 15; shot 15_end2.png
adb shell pkill -f 'screencap -p /sdcard' || true
# pull the first 45 seconds of the actual fight, keyed off the game's own battle
# scene bundle line rather than a fixed clock time
BSTART=$(adb logcat -d | grep -a "scene/abscene_010101.data" | head -1 | awk '{print $2}' | cut -d. -f1)
echo "battle scene marker at ${BSTART:-none}"
# the battle opens on a loading screen and a comic story cutscene, so skip the story
# (its skip button sits top right) and keep capturing well past it
# frames alone keep landing on the wrong beat (loading, briefing, cutscene), so record
# the battle as video too and pull it out whole
if [ -n "$BSTART" ]; then
  adb shell rm -f /sdcard/battle.mp4 || true

fi
if [ -n "$BSTART" ]; then
  sleep 18
  adb shell input tap 1352 40 || true
  sleep 6
  adb shell input tap 1352 40 || true
  sleep 6
  adb shell input tap 1352 40 || true
fi
if [ -n "$BSTART" ]; then
  S0=$(date -d "$BSTART" +%s 2>/dev/null || echo 0)
  adb shell 'ls /sdcard/f_*.png' 2>/dev/null | tr -d '\r' > /tmp/shots/frames_on_device.txt || true
  pulled=0
  idx=0
  while read -r fpath; do
    idx=$((idx + 1))
    [ $((idx % 2)) -eq 0 ] || continue
    [ -z "$fpath" ] && continue
    t=$(basename "$fpath" | sed 's/^f_//; s/\.png$//')
    ts=$(date -d "${t:0:2}:${t:2:2}:${t:4:2}" +%s 2>/dev/null || echo 0)
    if [ "$S0" -gt 0 ] && [ "$ts" -ge $((S0 + 120)) ] && [ "$ts" -le $((S0 + 205)) ]; then
      adb pull "$fpath" /tmp/shots/ > /dev/null 2>&1 && pulled=$((pulled + 1))
    fi
  done < /tmp/shots/frames_on_device.txt
  echo "pulled $pulled fight frames"
fi
# screenrecord only writes the mp4 index when it ends on its own or gets SIGINT;
# pkill (SIGTERM) left a 744KB file with no moov atom that nothing could play
adb shell 'pid=$(pidof screenrecord); [ -n "$pid" ] && kill -2 $pid' || true
mkdir -p /tmp/shots/chunks
adb shell 'ls /sdcard/v_*.mp4' 2>/dev/null | tr -d '\r' > /tmp/shots/chunks.txt || true
while read -r vf; do
  [ -z "$vf" ] && continue
  adb pull "$vf" /tmp/shots/chunks/ > /dev/null 2>&1 || true
done < /tmp/shots/chunks.txt
ls -l /tmp/shots/chunks | tail -20 || true
for i in 1 2 3 4 5 6; do
  adb shell 'pidof screenrecord' > /dev/null 2>&1 || break
  sleep 3
done
adb shell ls -l /sdcard/battle.mp4 > /tmp/shots/battle_ls.txt 2>&1 || true
adb pull /sdcard/battle.mp4 /tmp/shots/battle.mp4 > /tmp/shots/battle_pull.txt 2>&1 || true
cat /tmp/shots/screenrecord.log /tmp/shots/battle_ls.txt /tmp/shots/battle_pull.txt || true
adb logcat -d > /tmp/shots/logcat.txt || true
adb logcat -d | grep -a "sahara" > /tmp/shots/sahara.txt || true
grep -a "Unity   :" /tmp/shots/logcat.txt > /tmp/shots/unity.txt || true
BIG=$(find /tmp/shots/chunks -name 'v_*.mp4' -size +25k 2>/dev/null | wc -l)
echo "usable takes over 25k: ${BIG}"
if [ "${BIG:-0}" -eq 0 ]; then
  echo "no usable takes: every recording is a black screen"
fi
ls -l /tmp/shots
exit 0
