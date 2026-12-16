package com.android.support;

import android.content.Context;
import java.io.File;
import java.io.FileWriter;
import java.io.IOException;

/**
 * The only thing the menu does: write one command per line into admin.txt next to the game's save.
 * The game's Lua layer watches that file, applies the command to its save table and asks the game
 * to re-draw the screen. Nothing here touches the engine.
 */
public class Bridge {
    public static final String FILE = "admin.txt";

    public static File file(Context ctx) {
        File dir = null;
        try {
            dir = ctx.getExternalFilesDir(null);
        } catch (Throwable ignored) {
        }
        if (dir == null) {
            dir = ctx.getFilesDir();
        }
        return new File(dir, FILE);
    }

    public static synchronized boolean send(Context ctx, String cmd) {
        try {
            File f = file(ctx);
            FileWriter w = new FileWriter(f, true);
            w.write(cmd);
            w.write("\n");
            w.flush();
            w.close();
            android.util.Log.i("Mod_menu", "sent [" + cmd + "] to " + f.getAbsolutePath());
            return true;
        } catch (Throwable t) {
            android.util.Log.e("Mod_menu", "send failed: " + t);
            return false;
        }
    }

    public static String where(Context ctx) {
        return file(ctx).getAbsolutePath();
    }

    /**
     * Copy the game's save into public Downloads so it survives an uninstall. The save lives in the
     * app's own files dir, which Android deletes on uninstall and which no file manager can reach
     * on Android 11+. Downloads is the one place a person can see and keep.
     */
    public static String exportSave(Context ctx) {
        File dir = ctx.getExternalFilesDir(null);
        if (dir == null) {
            return "no files dir";
        }
        File src = new File(dir, "sahara_offline_save.json");
        if (!src.exists()) {
            return "no save file yet";
        }
        try {
            String name = "sahara_save_" + System.currentTimeMillis() + ".json";
            if (android.os.Build.VERSION.SDK_INT >= 29) {
                android.content.ContentValues v = new android.content.ContentValues();
                v.put(android.provider.MediaStore.Downloads.DISPLAY_NAME, name);
                v.put(android.provider.MediaStore.Downloads.MIME_TYPE, "application/json");
                v.put(android.provider.MediaStore.Downloads.RELATIVE_PATH,
                        android.os.Environment.DIRECTORY_DOWNLOADS + "/SaharaLegend");
                android.net.Uri uri = ctx.getContentResolver()
                        .insert(android.provider.MediaStore.Downloads.EXTERNAL_CONTENT_URI, v);
                if (uri == null) {
                    return "insert failed";
                }
                java.io.OutputStream os = ctx.getContentResolver().openOutputStream(uri);
                copy(src, os);
                return "exported to Downloads/SaharaLegend/" + name;
            }
            File out = new File(android.os.Environment.getExternalStoragePublicDirectory(
                    android.os.Environment.DIRECTORY_DOWNLOADS), "SaharaLegend");
            out.mkdirs();
            copy(src, new java.io.FileOutputStream(new File(out, name)));
            return "exported to Downloads/SaharaLegend/" + name;
        } catch (Throwable t) {
            return "export failed: " + t;
        }
    }

    private static void copy(File src, java.io.OutputStream os) throws IOException {
        java.io.FileInputStream in = new java.io.FileInputStream(src);
        byte[] buf = new byte[8192];
        int n;
        while ((n = in.read(buf)) > 0) {
            os.write(buf, 0, n);
        }
        in.close();
        os.flush();
        os.close();
    }
}
