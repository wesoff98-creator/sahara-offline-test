package com.android.support;

import android.content.Context;
import android.graphics.Color;
import android.text.InputType;
import android.view.View;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.TextView;

/**
 * The menu's content. Every control writes one line into admin.txt through Bridge; the Lua layer
 * does the rest. Sections follow ADMIN_SPEC.md and grow one step at a time.
 */
public class SaharaMenu {

    public static final String ICON_B64 = "iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAYAAACqaXHeAAAA7ElEQVR42u2byxGAIAwFqcHxZBs2bUvWYBHagkD+LDPc3SUcJC+tsViu677OdwnI0b0kdFoZGtBpZFjCh5LgAR5CRARwNxER4c0kSH/wth9PGgmzoL07lAQraEkZbvCS4LMiSsG7SIgGPyJBHd4SfFSEmgBP+B4JJU9frQoywatIyAYvfhUywv+VUPb0xaogM7xIFSwtIHv5T1+DCvBTVYAABCAAAcsKqASPBK4AAhCAAAQoCCj/N8iDCAJ4E+RVmL4AnSF6g3SHyQeQECEjREqMnCBJUbLCpMWZF2BihJkhpsaYG2RylNnh0usD09+sxN9aBH4AAAAASUVORK5CYII=";

    private static final int TEXT = Color.parseColor("#e8e8ec");
    private static final int ACCENT = Color.parseColor("#d9a833");
    private static final int BTN = Color.parseColor("#23252d");
    private static final int ROW = Color.parseColor("#2c2f3a");

    private static Context ctx;

    private static void header(LinearLayout parent, String text) {
        TextView tv = new TextView(ctx);
        tv.setText(text);
        tv.setTextColor(ACCENT);
        tv.setTextSize(13.0f);
        tv.setPadding(8, 12, 8, 4);
        parent.addView(tv);
    }

    private static Button row(LinearLayout parent, String label, final String cmd) {
        Button b = new Button(ctx);
        b.setText(label);
        b.setTextColor(TEXT);
        b.setTextSize(13.0f);
        b.setAllCaps(false);
        b.setBackgroundColor(BTN);
        b.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) {
                Bridge.send(ctx, cmd);
            }
        });
        parent.addView(b);
        return b;
    }

    private static void inputRow(LinearLayout parent, String label, final String prefix) {
        TextView tv = new TextView(ctx);
        tv.setText(label);
        tv.setTextColor(TEXT);
        tv.setTextSize(12.0f);
        tv.setPadding(8, 10, 8, 2);
        parent.addView(tv);
        LinearLayout line = new LinearLayout(ctx);
        line.setOrientation(LinearLayout.HORIZONTAL);
        final EditText one = new EditText(ctx);
        one.setInputType(InputType.TYPE_CLASS_NUMBER);
        one.setTextSize(12.0f);
        one.setHint("id");
        final EditText two = new EditText(ctx);
        two.setInputType(InputType.TYPE_CLASS_NUMBER);
        two.setTextSize(12.0f);
        two.setHint("amount");
        Button go = new Button(ctx);
        go.setText("Set");
        go.setAllCaps(false);
        go.setTextSize(12.0f);
        go.setTextColor(TEXT);
        go.setBackgroundColor(BTN);
        go.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) {
                String a = one.getText().toString().trim();
                String b = two.getText().toString().trim();
                if (a.length() == 0) {
                    return;
                }
                if (b.length() == 0) {
                    b = "1";
                }
                Bridge.send(ctx, prefix + " " + a + " " + b);
            }
        });
        line.addView(one, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1.0f));
        line.addView(two, new LinearLayout.LayoutParams(0, LinearLayout.LayoutParams.WRAP_CONTENT, 1.0f));
        line.addView(go);
        parent.addView(line);
    }

    /** One section per kind, each row labelled with the game's own name and the id as a subtitle. */
    private static void nameSection(LinearLayout parent, String kind, String title, String verb) {
        header(parent, title);
        String[] all = Names.lines();
        int added = 0;
        for (int i = 0; i < all.length; i++) {
            String[] parts = all[i].split("\\|", 3);
            if (parts.length < 3 || !parts[0].equals(kind)) {
                continue;
            }
            String cmd;
            if (kind.equals("a")) {
                cmd = "lvl 99";
            } else if (kind.equals("w")) {
                cmd = "weapon " + parts[1] + " 5 1";
            } else if (kind.equals("c")) {
                cmd = "cp " + parts[1] + " 3";
            } else {
                cmd = "prop " + parts[1] + " 9999";
            }
            row(parent, parts[2] + "  (" + parts[1] + ")", cmd);
            added = added + 1;
        }
        if (added == 0) {
            row(parent, "(no names for " + kind + ")", "refresh 3001");
        }
    }

    public static void build(LinearLayout parent, Context context) {
        ctx = context;
        header(parent, "EVERYTHING");
        row(parent, "GIVE ALL (items, weapons, stages)", "all");

        nameSection(parent, "w", "WEAPONS BY NAME", "weapon");
        nameSection(parent, "a", "ACTORS BY NAME", "lvl");
        nameSection(parent, "c", "STAGES BY NAME", "cp");
        nameSection(parent, "i", "ITEMS BY NAME", "prop");

        header(parent, "RESOURCES");
        // ids read from the game's own tables: 1 is gold (ذهب), 2 is the blue crystal (كريستال)
        row(parent, "GOLD  +1000", "prop 1 1000");
        row(parent, "GEMS  +1000", "prop 2 1000");
        inputRow(parent, "Give prop (id, amount)", "prop");

        header(parent, "WEAPONS");
        row(parent, "ADD WEAPON 10101 (5 star)", "weapon 10101 5 1");
        inputRow(parent, "Add weapon (id, star)", "weapon");

        header(parent, "PLAYER");
        row(parent, "Actor level 99", "lvl 99");
        row(parent, "Actor level 1", "lvl 1");
        row(parent, "Save now", "save");

        header(parent, "PROGRESS");
        row(parent, "Clear 010101", "cp 010101 3");
        row(parent, "Clear 010102", "cp 010102 3");
        row(parent, "Clear 010103", "cp 010103 3");
        row(parent, "Refresh progress", "refresh 5001");

        header(parent, "STATE");
        row(parent, "Dump state to log", "dump");
        Button ex = row(parent, "EXPORT SAVE to Downloads", "dump");
        ex.setOnClickListener(new View.OnClickListener() {
            public void onClick(View v) {
                String r = Bridge.exportSave(ctx);
                android.util.Log.i("Mod_menu", "export: " + r);
                android.widget.Toast.makeText(ctx, r, android.widget.Toast.LENGTH_LONG).show();
            }
        });
    }
}
