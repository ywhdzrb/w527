package com.ex.ss;

import android.app.Activity;
import android.content.Context;
import android.graphics.Color;
import android.graphics.Typeface;
import android.graphics.drawable.GradientDrawable;
import android.os.Bundle;
import android.os.Handler;
import android.os.Looper;
import android.text.method.ScrollingMovementMethod;
import android.view.Gravity;
import android.view.View;
import android.view.WindowManager;
import android.widget.LinearLayout;
import android.widget.ScrollView;
import android.widget.TextView;

import java.io.BufferedReader;
import java.io.File;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.OutputStream;

/**
 * 展讯漏洞 root 工具界面。
 * 职责：展示 root 状态、触发 POC、输出执行日志。
 * 依赖：assets 里的 magiskinit64 / magisk-poc.sh / magisk-manager.apk，以及 libpoc.so 的 runPoc。
 */
public class MainActivity extends Activity {

    public native String runPoc(String homedir, String apk);

    static {
        System.loadLibrary("poc");
    }

    private TextView statusDot;
    private TextView statusText;
    private TextView actionButton;
    private TextView logView;
    private final Handler handler = new Handler(Looper.getMainLooper());
    private boolean running = false;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        getWindow().setStatusBarColor(Color.parseColor("#0D0F12"));
        getWindow().setNavigationBarColor(Color.parseColor("#0D0F12"));

        LinearLayout root = new LinearLayout(this);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(Color.parseColor("#0D0F12"));
        int pad = dp(20);
        root.setPadding(pad, dp(52), pad, pad);

        TextView title = new TextView(this);
        title.setText("Sprd Eazy SU");
        title.setTextColor(Color.parseColor("#F5F0E5"));
        title.setTextSize(26);
        title.setTypeface(null, Typeface.BOLD);
        root.addView(title);

        TextView subtitle = new TextView(this);
        subtitle.setText("W527 / UWS6152 临时 root");
        subtitle.setTextColor(Color.parseColor("#7D8590"));
        subtitle.setTextSize(13);
        subtitle.setPadding(0, dp(6), 0, dp(22));
        root.addView(subtitle);

        LinearLayout statusCard = makeCard();
        LinearLayout statusRow = new LinearLayout(this);
        statusRow.setOrientation(LinearLayout.HORIZONTAL);
        statusRow.setGravity(Gravity.CENTER_VERTICAL);

        statusDot = new TextView(this);
        statusDot.setText("●");
        statusDot.setTextSize(16);
        statusDot.setTextColor(Color.parseColor("#6B7280"));
        statusRow.addView(statusDot);

        statusText = new TextView(this);
        statusText.setText("检测中");
        statusText.setTextColor(Color.parseColor("#C9CED6"));
        statusText.setTextSize(15);
        statusText.setPadding(dp(10), 0, 0, 0);
        statusRow.addView(statusText);
        statusCard.addView(statusRow);
        root.addView(statusCard);

        actionButton = new TextView(this);
        actionButton.setText("获取 ROOT");
        actionButton.setTextColor(Color.parseColor("#0D0F12"));
        actionButton.setTextSize(17);
        actionButton.setTypeface(null, Typeface.BOLD);
        actionButton.setGravity(Gravity.CENTER);
        actionButton.setPadding(0, dp(16), 0, dp(16));
        GradientDrawable btnBg = new GradientDrawable();
        btnBg.setColor(Color.parseColor("#4ADE80"));
        btnBg.setCornerRadius(dp(14));
        actionButton.setBackground(btnBg);
        LinearLayout.LayoutParams btnParams = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, LinearLayout.LayoutParams.WRAP_CONTENT);
        btnParams.topMargin = dp(18);
        actionButton.setLayoutParams(btnParams);
        actionButton.setOnClickListener(v -> startPoc());
        root.addView(actionButton);

        TextView logTitle = new TextView(this);
        logTitle.setText("日志");
        logTitle.setTextColor(Color.parseColor("#7D8590"));
        logTitle.setTextSize(12);
        logTitle.setPadding(0, dp(20), 0, dp(8));
        root.addView(logTitle);

        ScrollView scroll = new ScrollView(this);
        scroll.setBackgroundColor(Color.parseColor("#11141A"));
        GradientDrawable logBg = new GradientDrawable();
        logBg.setColor(Color.parseColor("#11141A"));
        logBg.setCornerRadius(dp(12));
        scroll.setBackground(logBg);
        logView = new TextView(this);
        logView.setTextColor(Color.parseColor("#9BA3AE"));
        logView.setTextSize(11);
        logView.setTypeface(Typeface.MONOSPACE);
        logView.setPadding(dp(14), dp(12), dp(14), dp(12));
        logView.setMovementMethod(new ScrollingMovementMethod());
        scroll.addView(logView);
        LinearLayout.LayoutParams scrollParams = new LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.MATCH_PARENT, 0, 1f);
        scroll.setLayoutParams(scrollParams);
        root.addView(scroll);

        setContentView(root);
        checkRoot();
    }

    private LinearLayout makeCard() {
        LinearLayout card = new LinearLayout(this);
        card.setOrientation(LinearLayout.VERTICAL);
        GradientDrawable bg = new GradientDrawable();
        bg.setColor(Color.parseColor("#161A21"));
        bg.setCornerRadius(dp(16));
        card.setBackground(bg);
        int p = dp(16);
        card.setPadding(p, p, p, p);
        return card;
    }

    private int dp(int value) {
        return Math.round(value * getResources().getDisplayMetrics().density);
    }

    private void log(String line) {
        handler.post(() -> {
            logView.append(line + "\n");
            if (logView.getParent() instanceof ScrollView) {
                ((ScrollView) logView.getParent()).fullScroll(View.FOCUS_DOWN);
            }
        });
    }

    private void setStatus(boolean rooted) {
        handler.post(() -> {
            statusDot.setTextColor(Color.parseColor(rooted ? "#4ADE80" : "#6B7280"));
            statusText.setText(rooted ? "已 ROOT" : "未 ROOT");
            statusText.setTextColor(Color.parseColor(rooted ? "#4ADE80" : "#C9CED6"));
            actionButton.setText(rooted ? "重新执行 POC" : "获取 ROOT");
        });
    }

    private void checkRoot() {
        new Thread(() -> {
            boolean ok = execExists("id -u").trim().equals("0");
            setStatus(ok);
        }).start();
    }

    private String execExists(String cmd) {
        try {
            Process p = Runtime.getRuntime().exec(new String[]{"su", "-c", cmd});
            BufferedReader r = new BufferedReader(new InputStreamReader(p.getInputStream()));
            StringBuilder sb = new StringBuilder();
            String line;
            while ((line = r.readLine()) != null) sb.append(line).append("\n");
            p.waitFor();
            return sb.toString();
        } catch (Exception e) {
            return "";
        }
    }

    private void startPoc() {
        if (running) return;
        running = true;
        actionButton.setEnabled(false);
        logView.setText("");
        log("开始执行 POC ...");

        File home = getFilesDir();
        extractAssets(home);
        File apk = new File(home, "magisk-manager.apk");

        new Thread(() -> {
            try {
                String result = runPoc(home.getAbsolutePath(), apk.getAbsolutePath());
                if (result != null && !result.isEmpty()) {
                    for (String line : result.split("\n")) log(line);
                }
                log("POC 返回，检查 root 状态 ...");
                Thread.sleep(800);
                boolean ok = execExists("id -u").trim().equals("0");
                setStatus(ok);
                log(ok ? "ROOT 成功" : "ROOT 失败，查看日志");
            } catch (Exception e) {
                log("异常: " + e.getMessage());
            } finally {
                running = false;
                handler.post(() -> actionButton.setEnabled(true));
            }
        }).start();
    }

    private void extractAssets(File home) {
        // 原版把 assets 的 magiskinit64 落地成 magiskinit，脚本依赖这个文件名
        extractAsset("magiskinit64", new File(home, "magiskinit"));
        extractAsset("magisk", new File(home, "magisk"));
        extractAsset("magiskpolicy", new File(home, "magiskpolicy"));
        extractAsset("magisk-poc.sh", new File(home, "magisk-poc.sh"));
        extractAsset("magisk-manager.apk", new File(home, "magisk-manager.apk"));
    }

    private void extractAsset(String assetName, File target) {
        try {
            InputStream in = getAssets().open(assetName);
            OutputStream out = new FileOutputStream(target);
            byte[] buf = new byte[8192];
            int n;
            while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
            out.close();
            in.close();
            // 关键：magiskinit 必须可执行，否则 magiskpolicy/magisk 会以 126 退出
            target.setReadable(true, false);
            target.setExecutable(true, false);
        } catch (Exception e) {
            log("资源解压失败: " + assetName + " " + e.getMessage());
        }
    }
}
