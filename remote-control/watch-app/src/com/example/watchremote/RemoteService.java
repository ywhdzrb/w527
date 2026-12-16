package com.example.watchremote;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.Service;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.net.ConnectivityManager;
import android.net.Network;
import android.net.NetworkCapabilities;
import android.os.Build;
import android.os.IBinder;
import android.util.Base64;
import android.util.Log;

import org.json.JSONObject;

import java.io.BufferedReader;
import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.io.InputStreamReader;
import java.io.OutputStreamWriter;
import java.io.Writer;
import java.net.InetSocketAddress;
import java.net.Socket;
import java.nio.charset.StandardCharsets;

/**
 * 手表远程控制前台服务。
 *
 * 主动连接电脑的公网 IPv6（TCP），JSON 行协议收发命令与屏幕帧。
 * 依赖 KSU root 执行 screencap / input 命令。
 */
public class RemoteService extends Service {

    public static final String TAG = "WatchRemote";
    private static final String CHANNEL_ID = "watchremote";
    private static final int NOTIFY_ID = 1;

    private volatile Socket socket;
    private volatile Writer out;
    private volatile boolean streaming = false;
    private volatile boolean running = true;
    private Thread readerThread;
    private Thread streamThread;

    private String host = "";
    private int port = 9443;
    private String token = "";

    @Override
    public void onCreate() {
        super.onCreate();
        startForeground(NOTIFY_ID, buildNotification());
    }

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        SharedPreferences sp = getSharedPreferences("config", MODE_PRIVATE);
        host = sp.getString("host", "");
        port = sp.getInt("port", 9443);
        token = sp.getString("token", "");
        if (host.isEmpty() || token.isEmpty()) {
            Log.w(TAG, "config missing");
            stopSelf();
            return START_NOT_STICKY;
        }
        if (readerThread == null || !readerThread.isAlive()) {
            readerThread = new Thread(new Runnable() {
                @Override
                public void run() {
                    connectLoop();
                }
            }, "watchremote-conn");
            readerThread.start();
        }
        return START_STICKY;
    }

    private void connectLoop() {
        while (running) {
            try {
                connectOnce();
            } catch (Exception e) {
                Log.w(TAG, "connect error: " + e);
            }
            try {
                Thread.sleep(5000);
            } catch (InterruptedException ignored) {
            }
        }
    }

    /**
     * 依次尝试默认网络和其余已连接网络（WiFi 与 LTE 之间自动切换）。
     * 家庭 WiFi 的 AP 隔离会阻断同网段直连，此时绑定蜂窝网络走公网 IPv6。
     */
    private Socket connectAnyNetwork() throws Exception {
        Exception last = null;
        try {
            Socket s = new Socket();
            s.connect(new InetSocketAddress(host, port), 6000);
            return s;
        } catch (Exception e) {
            last = e;
            Log.w(TAG, "default network failed: " + e);
        }
        ConnectivityManager cm = (ConnectivityManager) getSystemService(Context.CONNECTIVITY_SERVICE);
        if (cm != null) {
            for (Network net : cm.getAllNetworks()) {
                NetworkCapabilities caps = cm.getNetworkCapabilities(net);
                if (caps == null) {
                    continue;
                }
                if (!caps.hasTransport(NetworkCapabilities.TRANSPORT_CELLULAR)
                        && !caps.hasTransport(NetworkCapabilities.TRANSPORT_WIFI)) {
                    continue;
                }
                try {
                    Socket s = new Socket();
                    net.bindSocket(s);
                    s.connect(new InetSocketAddress(host, port), 6000);
                    Log.i(TAG, "connected via network transport");
                    return s;
                } catch (Exception e) {
                    last = e;
                    Log.w(TAG, "network attempt failed: " + e);
                }
            }
        }
        throw last != null ? last : new java.io.IOException("no network");
    }

    private void connectOnce() throws Exception {
        Socket s = connectAnyNetwork();
        socket = s;
        out = new OutputStreamWriter(s.getOutputStream(), StandardCharsets.UTF_8);
        sendJson("{\"type\":\"hello\",\"token\":\"" + token + "\"}");
        BufferedReader in = new BufferedReader(
                new InputStreamReader(s.getInputStream(), StandardCharsets.UTF_8));
        String line;
        while ((line = in.readLine()) != null) {
            try {
                handleCommand(new JSONObject(line));
            } catch (Exception e) {
                Log.w(TAG, "cmd error: " + e);
            }
        }
        streaming = false;
        socket = null;
        out = null;
    }

    private synchronized void sendJson(String json) {
        Writer w = out;
        if (w == null) {
            return;
        }
        try {
            w.write(json);
            w.write("\n");
            w.flush();
        } catch (Exception e) {
            Log.w(TAG, "send error: " + e);
        }
    }

    private void sendStatus(String msg) {
        sendJson("{\"type\":\"status\",\"msg\":" + JSONObject.quote(msg) + "}");
    }

    private void handleCommand(JSONObject o) {
        String cmd = o.optString("cmd");
        switch (cmd) {
            case "start_stream":
                streaming = true;
                startStreaming();
                sendStatus("streaming");
                break;
            case "stop_stream":
                streaming = false;
                break;
            case "tap":
                execRoot("input tap " + o.optInt("x") + " " + o.optInt("y"));
                break;
            case "swipe":
                execRoot("input swipe " + o.optInt("x1") + " " + o.optInt("y1") + " "
                        + o.optInt("x2") + " " + o.optInt("y2") + " " + o.optInt("ms", 300));
                break;
            case "text":
                execRoot("input text '" + o.optString("s").replace("'", "") + "'");
                break;
            case "key":
                execRoot("input keyevent " + o.optInt("code"));
                break;
            case "wake":
                execRoot("input keyevent 224");
                break;
            case "shell":
                String result = execRoot(o.optString("command"));
                sendStatus(result);
                break;
            default:
                sendStatus("unknown cmd: " + cmd);
        }
    }

    private void startStreaming() {
        if (streamThread != null && streamThread.isAlive()) {
            return;
        }
        streamThread = new Thread(new Runnable() {
            @Override
            public void run() {
                streamLoop();
            }
        }, "watchremote-stream");
        streamThread.start();
    }

    private void streamLoop() {
        while (running && streaming) {
                long t0 = System.currentTimeMillis();
                try {
                    byte[] jpeg = screenshotJpeg();
                    if (jpeg != null && streaming) {
                        sendJson("{\"type\":\"frame\",\"w\":408,\"h\":502,\"data\":\""
                                + Base64.encodeToString(jpeg, Base64.NO_WRAP) + "\"}");
                    }
                } catch (Exception e) {
                    Log.w(TAG, "frame error: " + e);
                }
                long sleep = 600 - (System.currentTimeMillis() - t0);
                if (sleep > 0) {
                    try {
                        Thread.sleep(sleep);
                    } catch (InterruptedException ignored) {
                    }
                }
        }
    }

    /** 通过 root 执行 screencap 取 PNG，压成 JPEG */
    private byte[] screenshotJpeg() throws Exception {
        Process p = Runtime.getRuntime().exec(new String[]{"su", "-c", "screencap -p"});
        ByteArrayOutputStream bos = new ByteArrayOutputStream();
        InputStream is = p.getInputStream();
        byte[] buf = new byte[65536];
        int n;
        while ((n = is.read(buf)) > 0) {
            bos.write(buf, 0, n);
        }
        p.waitFor();
        byte[] png = bos.toByteArray();
        Bitmap bmp = BitmapFactory.decodeByteArray(png, 0, png.length);
        if (bmp == null) {
            return null;
        }
        ByteArrayOutputStream jpg = new ByteArrayOutputStream();
        bmp.compress(Bitmap.CompressFormat.JPEG, 55, jpg);
        bmp.recycle();
        return jpg.toByteArray();
    }

    private String execRoot(String shellCmd) {
        try {
            Process p = Runtime.getRuntime().exec(new String[]{"su", "-c", shellCmd});
            ByteArrayOutputStream bos = new ByteArrayOutputStream();
            InputStream is = p.getInputStream();
            byte[] buf = new byte[8192];
            int n;
            while ((n = is.read(buf)) > 0) {
                bos.write(buf, 0, n);
                if (bos.size() > 16384) {
                    break;
                }
            }
            p.waitFor();
            return bos.toString("UTF-8");
        } catch (Exception e) {
            return "exec error: " + e;
        }
    }

    private Notification buildNotification() {
        Notification.Builder b;
        if (Build.VERSION.SDK_INT >= 26) {
            NotificationChannel ch = new NotificationChannel(CHANNEL_ID, "watchremote",
                    NotificationManager.IMPORTANCE_MIN);
            NotificationManager nm = getSystemService(NotificationManager.class);
            if (nm != null) {
                nm.createNotificationChannel(ch);
            }
            b = new Notification.Builder(this, CHANNEL_ID);
        } else {
            b = new Notification.Builder(this);
        }
        return b.setContentTitle("远程控制已开启")
                .setContentText("等待连接")
                .setSmallIcon(android.R.drawable.ic_menu_view)
                .setOngoing(true)
                .build();
    }

    @Override
    public void onDestroy() {
        running = false;
        streaming = false;
        try {
            if (socket != null) {
                socket.close();
            }
        } catch (Exception ignored) {
        }
        super.onDestroy();
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }
}
