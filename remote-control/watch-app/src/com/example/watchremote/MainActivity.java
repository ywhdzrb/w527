package com.example.watchremote;

import android.app.Activity;
import android.content.Intent;
import android.content.SharedPreferences;
import android.net.Uri;
import android.os.Build;
import android.os.Bundle;
import android.os.PowerManager;
import android.provider.Settings;
import android.text.InputType;
import android.view.Gravity;
import android.view.View;
import android.view.ViewGroup;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;
import android.widget.Toast;

/** 配置界面：服务器 IPv6 / 端口 / token，启动后台服务。 */
public class MainActivity extends Activity {

    private EditText hostEt;
    private EditText portEt;
    private EditText tokenEt;
    private TextView statusTv;

    @SuppressWarnings("deprecation")
    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        int pad = Math.round(12 * getResources().getDisplayMetrics().density);
        ScrollView scroll = new ScrollView(this);
        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setPadding(pad, pad, pad, pad);
        scroll.addView(root);

        TextView title = new TextView(this);
        title.setText("手表远程控制");
        title.setTextSize(20);
        title.setGravity(Gravity.CENTER);
        root.addView(title);

        SharedPreferences sp = getSharedPreferences("config", MODE_PRIVATE);

        hostEt = new EditText(this);
        hostEt.setHint("服务器 IPv6（如 2409:...::100）");
        hostEt.setText(sp.getString("host", ""));
        hostEt.setInputType(InputType.TYPE_CLASS_TEXT);
        root.addView(hostEt, fullWidth());

        portEt = new EditText(this);
        portEt.setHint("端口（默认 9443）");
        portEt.setInputType(InputType.TYPE_CLASS_NUMBER);
        portEt.setText(String.valueOf(sp.getInt("port", 9443)));
        root.addView(portEt, fullWidth());

        tokenEt = new EditText(this);
        tokenEt.setHint("token（与电脑端一致）");
        tokenEt.setText(sp.getString("token", ""));
        tokenEt.setInputType(InputType.TYPE_CLASS_TEXT);
        root.addView(tokenEt, fullWidth());

        Button save = new Button(this);
        save.setText("保存并启动");
        save.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                saveAndStart();
            }
        });
        root.addView(save, fullWidth());

        Button battery = new Button(this);
        battery.setText("允许后台运行（电池优化白名单）");
        battery.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                try {
                    Intent i = new Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS);
                    i.setData(Uri.parse("package:" + getPackageName()));
                    startActivity(i);
                } catch (Exception e) {
                    Toast.makeText(MainActivity.this, "请手动在设置中允许", Toast.LENGTH_LONG).show();
                }
            }
        });
        root.addView(battery, fullWidth());

        statusTv = new TextView(this);
        statusTv.setText("配置后点击保存并启动，App 会保持前台服务常驻。");
        statusTv.setTextSize(12);
        statusTv.setPadding(0, pad, 0, 0);
        root.addView(statusTv);

        setContentView(scroll);
    }

    private LinearLayout.LayoutParams fullWidth() {
        int pad = Math.round(4 * getResources().getDisplayMetrics().density);
        LinearLayout.LayoutParams lp = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        lp.topMargin = pad;
        return lp;
    }

    private void saveAndStart() {
        String host = hostEt.getText().toString().trim();
        String token = tokenEt.getText().toString().trim();
        int port;
        try {
            port = Integer.parseInt(portEt.getText().toString().trim());
        } catch (Exception e) {
            port = 9443;
        }
        if (host.isEmpty() || token.isEmpty()) {
            Toast.makeText(this, "请填写服务器地址和 token", Toast.LENGTH_LONG).show();
            return;
        }
        getSharedPreferences("config", MODE_PRIVATE).edit()
                .putString("host", host)
                .putInt("port", port)
                .putString("token", token)
                .apply();

        PowerManager pm = (PowerManager) getSystemService(POWER_SERVICE);
        if (pm != null && !pm.isIgnoringBatteryOptimizations(getPackageName())) {
            try {
                Intent i = new Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS);
                i.setData(Uri.parse("package:" + getPackageName()));
                startActivity(i);
            } catch (Exception ignored) {
            }
        }

        Intent svc = new Intent(this, RemoteService.class);
        if (Build.VERSION.SDK_INT >= 26) {
            startForegroundService(svc);
        } else {
            startService(svc);
        }
        statusTv.setText("已启动。请确保电脑端服务在运行，且手表能访问服务器的 IPv6。");
        Toast.makeText(this, "服务已启动", Toast.LENGTH_SHORT).show();
    }
}
