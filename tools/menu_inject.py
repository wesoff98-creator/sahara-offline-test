#!/usr/bin/env python3
"""Put the VΞΠΘΜ menu into the decoded game APK.

usage: menu_inject.py <decoded-apk-dir> <classes.dex>
- copies the menu's dex in as classes3.dex
- makes com.android.support.MainActivity the launcher and takes the LAUNCHER filter off the game's
  own activity
- adds the overlay permission and the menu's service
"""
import os
import shutil
import sys

NS = "http://schemas.android.com/apk/res/android"
MENU_ACT = "com.android.support.MainActivity"
MENU_SVC = "com.android.support.Launcher"
GAME_ACT = "com.ziipin.parkour.MainActivity"


def main():
    root, dex = sys.argv[1], sys.argv[2]
    shutil.copyfile(dex, os.path.join(root, "classes3.dex"))

    man = os.path.join(root, "AndroidManifest.xml")
    with open(man, "r", encoding="utf-8") as f:
        text = f.read()

    # 1. permission
    if "SYSTEM_ALERT_WINDOW" not in text:
        text = text.replace(
            '<uses-permission android:name="android.permission.INTERNET"/>',
            '<uses-permission android:name="android.permission.INTERNET"/>\n'
            '    <uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW"/>',
            1,
        )

    # 2. take the launcher filter off the game's activity, put it on ours
    lines = text.split("\n")
    out = []
    i = 0
    moved = False
    while i < len(lines):
        line = lines[i]
        if ('android:name="%s"' % GAME_ACT) in line and "<activity" in line:
            # copy this activity block, drop the LAUNCHER filter from it
            block = [line]
            i += 1
            depth = 1
            while i < len(lines):
                block.append(lines[i])
                if "<activity" in lines[i]:
                    depth += 1
                if "</activity>" in lines[i]:
                    depth -= 1
                    if depth == 0:
                        break
                i += 1
            inner = "\n".join(block)
            if "android.intent.category.LAUNCHER" in inner:
                inner = inner.replace(
                    '<category android:name="android.intent.category.LAUNCHER"/>', ""
                )
                inner = inner.replace(
                    '<action android:name="android.intent.action.MAIN"/>', ""
                )
                moved = True
            out.append(inner)
            i += 1
            continue
        out.append(line)
        i += 1
    text = "\n".join(out)

    menu_activity = (
        '        <activity android:name="%s" android:exported="true">\n'
        '            <intent-filter>\n'
        '                <action android:name="android.intent.action.MAIN"/>\n'
        '                <category android:name="android.intent.category.LAUNCHER"/>\n'
        '            </intent-filter>\n'
        '        </activity>\n'
        '        <service android:name="%s" android:enabled="true" android:exported="true" android:stopWithTask="true"/>\n'
    ) % (MENU_ACT, MENU_SVC)
    text = text.replace("</application>", menu_activity + "    </application>", 1)

    with open(man, "w", encoding="utf-8") as f:
        f.write(text)

    print("launcher moved:", moved)
    print("menu activity added:", MENU_ACT in text)
    print("dex placed: classes3.dex")


if __name__ == "__main__":
    main()
