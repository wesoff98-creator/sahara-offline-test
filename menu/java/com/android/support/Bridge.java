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
            return true;
        } catch (Throwable t) {
            return false;
        }
    }

    public static String where(Context ctx) {
        return file(ctx).getAbsolutePath();
    }
}
