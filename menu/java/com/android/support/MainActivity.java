package com.android.support;

import android.app.Activity;
import android.content.Intent;
import android.os.Bundle;
import android.util.Log;

public class MainActivity extends Activity {

    //Only if you have changed MainActivity to yours and you wanna call game's activity.
    public String GameActivity = "com.ziipin.parkour.MainActivity";
    public boolean hasLaunched = false;

    //To call onCreate, please refer to README.md
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        /*Thread.setDefaultUncaughtExceptionHandler(
                new Thread.UncaughtExceptionHandler() {
                    @Override
                    public void uncaughtException(Thread thread, Throwable e) {
                        Log.e("AppCrash", "Error just lunched ");
                    }
                });*/


        //To launch game activity
        if (!hasLaunched) {
            try {
                final Class<?> game = Class.forName(MainActivity.this.GameActivity);
                hasLaunched = true;
                // Start the overlay service first, and give it a moment to reach startForeground(),
                // because the game blocks the main thread as soon as it starts loading and Android
                // kills the process if the service has not reported in by then.
                Main.Start(this);
                new android.os.Handler(android.os.Looper.getMainLooper()).postDelayed(new Runnable() {
                    public void run() {
                        MainActivity.this.startActivity(new Intent(MainActivity.this, game));
                    }
                }, 900);
                return;
            } catch (ClassNotFoundException e) {
                Log.e("Mod_menu", "Error. Game's main activity does not exist");
                //Uncomment this if you are following METHOD 2 to launch menu
                //Toast.makeText(MainActivity.this, "Error. Game's main activity does not exist", Toast.LENGTH_LONG).show();
            }
        }

        //Launch mod menu.
       // Main.StartWithoutPermission(this);
        Main.Start(this);
    }

    // v194: if he grants "display over other apps" and comes back, start the menu without making
    // him relaunch the game a second time.
    @Override
    protected void onResume() {
        super.onResume();
        if (android.os.Build.VERSION.SDK_INT >= 23 && android.provider.Settings.canDrawOverlays(this)) {
            Main.startMenuService(this);
        }
    }
}
