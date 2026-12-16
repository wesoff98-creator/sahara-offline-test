package com.android.support;

import android.app.Activity;
import android.content.Context;
import android.widget.Toast;

public class Main {

    private static void CheckOverlayPermission(Context context) {
        boolean can = (android.os.Build.VERSION.SDK_INT < 23) || android.provider.Settings.canDrawOverlays(context);
        android.util.Log.i("Mod_menu", "start: sdk=" + android.os.Build.VERSION.SDK_INT + " canDrawOverlays=" + can + " ctx=" + context.getClass().getName());
        if (!can) {
            try {
                android.content.Intent i = new android.content.Intent(
                        android.provider.Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                        android.net.Uri.parse("package:" + context.getPackageName()));
                i.addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK);
                context.startActivity(i);
                Toast.makeText(context, "Allow drawing over other apps, then reopen the game", Toast.LENGTH_LONG).show();
                return;
            } catch (Throwable ignored) {
            }
        }
        StartWithoutPermission(context);
    }

    public static void StartWithoutPermission(Context context) {
        android.util.Log.i("Mod_menu", "StartWithoutPermission: entering");
        CrashHandler.init(context);
        if (context instanceof Activity) {
            //Check if context is an Activity.
            Menu menu = new Menu(context);
            menu.SetWindowManagerActivity();
            menu.ShowMenu();
            android.util.Log.i("Mod_menu", "menu shown from activity");
        } else {
            Toast.makeText(context, "Failed to launch the mod menu\n", Toast.LENGTH_LONG).show();
        }
    }

    public static void Start(Context context) {
        android.util.Log.i("Mod_menu", "Start called");
        CrashHandler.init(context);
        CheckOverlayPermission(context);
    }
}