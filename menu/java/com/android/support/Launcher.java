package com.android.support;

import android.app.ActivityManager;
import android.app.Service;
import android.content.Intent;
import android.os.Handler;
import android.os.IBinder;
import android.view.View;

public class Launcher extends Service {

    Menu menu;

    private static final String CHANNEL = "sahara_menu";
    private static final int NOTIF_ID = 77;

    /**
     * Android kills the process if a service started with startForegroundService() has not called
     * startForeground() within about five seconds. The game's own activity blocks the main thread
     * while it loads its asset bundles, so this has to be the first thing the service does.
     */
    private void goForeground() {
        try {
            android.app.Notification.Builder b;
            if (android.os.Build.VERSION.SDK_INT >= 26) {
                android.app.NotificationManager nm =
                        (android.app.NotificationManager) getSystemService(NOTIFICATION_SERVICE);
                if (nm != null && nm.getNotificationChannel(CHANNEL) == null) {
                    nm.createNotificationChannel(new android.app.NotificationChannel(
                            CHANNEL, "Sahara menu", android.app.NotificationManager.IMPORTANCE_LOW));
                }
                b = new android.app.Notification.Builder(this, CHANNEL);
            } else {
                b = new android.app.Notification.Builder(this);
            }
            b.setContentTitle("Sahara Legend offline");
            b.setContentText("menu ready");
            b.setSmallIcon(android.R.drawable.ic_menu_manage);
            b.setOngoing(true);
            startForeground(NOTIF_ID, b.build());
            android.util.Log.i("Mod_menu", "foreground ok");
        } catch (Throwable t) {
            android.util.Log.e("Mod_menu", "foreground failed: " + t);
        }
    }

    //When this Class is called the code in this function will be executed
    @Override
    public void onCreate() {
        super.onCreate();
        goForeground();

        writeSeed();

        menu = new Menu(this);
        menu.SetWindowManagerWindowService();
        menu.ShowMenu();

        //Create a handler for this Class
        final Handler handler = new Handler();
        handler.post(new Runnable() {
            public void run() {
               Thread();
                handler.postDelayed(this, 1000);
            }
        });
    }

    /** Drop the GIVE ALL tables next to the save so the Lua side can read them. */
    private void writeSeed() {
        try {
            java.io.File dir = getExternalFilesDir(null);
            if (dir == null) {
                dir = getFilesDir();
            }
            java.io.File f = new java.io.File(dir, "sahara_seed.json");
            if (f.exists() && f.length() > 1000) {
                return;
            }
            java.io.FileWriter w = new java.io.FileWriter(f, false);
            w.write(Seed.DATA);
            w.flush();
            w.close();
            android.util.Log.i("Mod_menu", "seed written " + f.getAbsolutePath() + " " + f.length());
        } catch (Throwable t) {
            android.util.Log.e("Mod_menu", "seed write failed: " + t);
        }
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }

    //Check if we are still in the game. If now our menu and menu button will dissapear
    private boolean isNotInGame() {
        ActivityManager.RunningAppProcessInfo runningAppProcessInfo = new ActivityManager.RunningAppProcessInfo();
        ActivityManager.getMyMemoryState(runningAppProcessInfo);
        return runningAppProcessInfo.importance != 100;
    }

    private void Thread() {
        if (isNotInGame()) {
            menu.setVisibility(View.INVISIBLE);
        } else {
            menu.setVisibility(View.VISIBLE);
        }
    }

    //Destroy our View
    public void onDestroy() {
        super.onDestroy();
        menu.onDestroy();
    }

    //Same as above so it wont crash in the background and therefore use alot of Battery life
    public void onTaskRemoved(Intent intent) {
        super.onTaskRemoved(intent);
        try {
            Thread.sleep(100);
        } catch (InterruptedException e) {
            e.printStackTrace();
        }
        stopSelf();
    }

    //Override our Start Command so the Service doesnt try to recreate itself when the App is closed
    public int onStartCommand(Intent intent, int i, int i2) {
        return Service.START_NOT_STICKY;
    }
}
