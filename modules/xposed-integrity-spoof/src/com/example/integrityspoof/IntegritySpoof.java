package com.example.integrityspoof;

import android.app.Activity;
import android.app.PendingIntent;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.Bundle;
import android.util.Base64;

import java.io.File;
import java.nio.charset.StandardCharsets;

import de.robv.android.xposed.IXposedHookLoadPackage;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;

/**
 * 设备完整性伪装模块。
 *
 * 目标应用常见的三层检测：
 * 1) Play Integrity API（Play Core 的 IntegrityManager / IntegrityTokenResponse）
 * 2) Build 属性（FINGERPRINT / TAGS / MODEL）
 * 3) 本地 root 痕迹（su 文件、Runtime.exec、Magisk 包名）
 *
 * 本模块只 hook Java 层，对 native 检测无效。
 * 如果目标应用把 token 发到自己的服务器验签，伪造的 JWT 会被拒，
 * 只有本地解析 verdict 的应用才会被绕过。
 */
public class IntegritySpoof implements IXposedHookLoadPackage {

    private static final String[] ROOT_PATHS = {
        "/su", "/system/bin/su", "/system/xbin/su", "/sbin/su",
        "/data/local/su", "/data/local/bin/su", "/data/local/xbin/su",
        "/system/sd/xbin/su", "/system/bin/failsafe/su",
        "/sbin/magisk", "/system/xbin/magisk", "/debug_ramdisk/magisk",
        "/data/adb/magisk", "/data/adb/modules", "/data/adb/ksu",
        "/system/app/Superuser.apk", "/system/app/MagiskManager"
    };

    private static final String[] HIDDEN_PKGS = {
        "com.topjohnwu.magisk", "org.lsposed.manager",
        "com.example.webpfix", "com.example.integrityspoof",
        "moe.shizuku.privileged.api"
    };

    @Override
    public void handleLoadPackage(XC_LoadPackage.LoadPackageParam lp) throws Throwable {
        if (!lp.processName.equals(lp.packageName)) {
            return;
        }
        spoofBuild();
        hookFileExists();
        hookRuntimeExec();
        hookPackageManager(lp);
        hookPlayIntegrity(lp, lp.packageName);
        if ("com.android.vending".equals(lp.packageName)) {
            hookPlayStoreCertification(lp);
        }
        if ("com.dw.launcher".equals(lp.packageName)) {
            hookLauncherFullscreen();
        }
        XposedBridge.log("IntegritySpoof: active in " + lp.packageName);
    }

    /**
     * 控制中心按钮的玻璃高光：FunBaseLayout 用 GradientDrawable（渐变）设置到
     * com.dw.downmenu.view.blur.ShapeBlurView 上。把渐变背景替换成纯色，去掉高光。
     */
    private void hookStatusBarGlass(de.robv.android.xposed.callbacks.XC_LoadPackage.LoadPackageParam lp) {
        try {
            XC_MethodHook hook = new XC_MethodHook() {
                @Override
                protected void afterHookedMethod(MethodHookParam param) {
                    try {
                        int id = (int) param.args[0];
                        if (id == 0x7f0800b5 || id == 0x7f0800b6
                                || id == 0x7f08009f || id == 0x7f0800bc) {
                            param.setResult(new android.graphics.drawable.ColorDrawable(
                                0xFF1A1A1A));
                        }
                    } catch (Throwable ignored) {
                    }
                }
            };
            XposedHelpers.findAndHookMethod(android.content.res.Resources.class,
                "getDrawable", int.class, hook);
            XposedHelpers.findAndHookMethod(android.content.res.Resources.class,
                "getDrawable", int.class, android.content.res.Resources.Theme.class, hook);
            XposedHelpers.findAndHookMethod(android.content.res.Resources.class,
                "getDrawableForDensity", int.class, int.class,
                android.content.res.Resources.Theme.class, hook);
            // 直接 hook View.setBackground：如果背景是 oval/round20 形状，替换成纯色
            XposedHelpers.findAndHookMethod(android.view.View.class, "setBackground",
                android.graphics.drawable.Drawable.class, new XC_MethodHook() {
                    @Override
                    protected void beforeHookedMethod(MethodHookParam param) {
                        try {
                            Object bg = param.args[0];
                            if (bg instanceof android.graphics.drawable.GradientDrawable) {
                                String cls = param.thisObject.getClass().getName();
                                if (cls.contains("AppCompatImageView")
                                        || cls.contains("TextView")) {
                                    param.args[0] = new android.graphics.drawable.ColorDrawable(
                                        0xFF1A1A1A);
                                }
                            }
                        } catch (Throwable ignored) {
                        }
                    }
                });
            XposedBridge.log("IntegritySpoof: button bg hooks installed");
        } catch (Throwable t) {
            XposedBridge.log("IntegritySpoof: button bg hook failed: " + t);
        }
    }

    private void hookLauncherFullscreen() {
        try {
            XposedHelpers.findAndHookMethod(
                android.app.Activity.class, "onResume", new XC_MethodHook() {
                    @Override
                    protected void afterHookedMethod(MethodHookParam param) {
                        try {
                            android.app.Activity a = (android.app.Activity) param.thisObject;
                            a.getWindow().clearFlags(
                                android.view.WindowManager.LayoutParams.FLAG_FULLSCREEN);
                            a.getWindow().getDecorView().setSystemUiVisibility(
                                android.view.View.SYSTEM_UI_FLAG_LAYOUT_STABLE);
                            XposedBridge.log("IntegritySpoof: launcher fullscreen cleared");
                        } catch (Throwable ignored) {
                        }
                    }
                });
        } catch (Throwable t) {
            XposedBridge.log("IntegritySpoof: launcher hook failed: " + t);
        }
    }

    /**
     * Play Store 自带的设备认证检查：
     * 1) 未认证时启动 UncertifiedDeviceActivity 显示全屏警告，这里创建后立即关闭
     * 2) GmsDeviceComplianceResponse 解析服务器返回的认证状态，把两个 boolean 置 true
     * 字段是混淆的 (int a, boolean b, PendingIntent c, boolean d, long e, byte[] f)，
     * b/d 的语义没有公开文档，宁可都置 true。
     */
    private void hookPlayStoreCertification(XC_LoadPackage.LoadPackageParam lp) {
        try {
            Class<?> cls = XposedHelpers.findClass(
                "com.google.android.gms.gmscompliance.ui.UncertifiedDeviceActivity", lp.classLoader);
            XposedHelpers.findAndHookMethod(cls, "onCreate", Bundle.class, new XC_MethodHook() {
                @Override
                protected void afterHookedMethod(MethodHookParam param) {
                    try {
                        ((Activity) param.thisObject).finish();
                        XposedBridge.log("IntegritySpoof: UncertifiedDeviceActivity closed");
                    } catch (Throwable ignored) {
                    }
                }
            });
        } catch (Throwable t) {
            XposedBridge.log("IntegritySpoof: UncertifiedDeviceActivity hook skip: " + t);
        }

        try {
            Class<?> resp = XposedHelpers.findClass(
                "com.google.android.gms.gmscompliance.GmsDeviceComplianceResponse", lp.classLoader);
            XposedHelpers.findAndHookConstructor(resp,
                int.class, boolean.class, PendingIntent.class, boolean.class, long.class, byte[].class,
                new XC_MethodHook() {
                    @Override
                    protected void beforeHookedMethod(MethodHookParam param) {
                        param.args[1] = true;
                        param.args[3] = true;
                    }
                });
            XposedBridge.log("IntegritySpoof: GmsDeviceComplianceResponse patched");
        } catch (Throwable t) {
            XposedBridge.log("IntegritySpoof: compliance response hook skip: " + t);
        }
    }

    private void spoofBuild() {
        try {
            XposedHelpers.setStaticObjectField(Build.class, "FINGERPRINT",
                "google/sargo/sargo:9/PQ3A.190801.002/5670241:user/release-keys");
            XposedHelpers.setStaticObjectField(Build.class, "TAGS", "release-keys");
            XposedHelpers.setStaticObjectField(Build.class, "TYPE", "user");
            XposedHelpers.setStaticObjectField(Build.class, "MODEL", "Pixel 3a");
            XposedHelpers.setStaticObjectField(Build.class, "BRAND", "google");
            XposedHelpers.setStaticObjectField(Build.class, "MANUFACTURER", "Google");
            XposedHelpers.setStaticObjectField(Build.class, "DEVICE", "sargo");
            XposedHelpers.setStaticObjectField(Build.class, "PRODUCT", "sargo");
            XposedBridge.log("IntegritySpoof: Build spoofed");
        } catch (Throwable t) {
            XposedBridge.log("IntegritySpoof: Build spoof failed: " + t);
        }
    }

    private void hookFileExists() {
        try {
            XposedHelpers.findAndHookMethod(File.class, "exists", new XC_MethodHook() {
                @Override
                protected void afterHookedMethod(MethodHookParam param) {
                    Object r = param.getResult();
                    if (!(r instanceof Boolean) || !((Boolean) r)) {
                        return;
                    }
                    File f = (File) param.thisObject;
                    String p = f.getAbsolutePath();
                    for (String root : ROOT_PATHS) {
                        if (p.equals(root) || p.startsWith(root + "/")) {
                            param.setResult(false);
                            return;
                        }
                    }
                }
            });
        } catch (Throwable t) {
            XposedBridge.log("IntegritySpoof: File.exists hook failed: " + t);
        }
    }

    private void hookRuntimeExec() {
        XC_MethodHook hook = new XC_MethodHook() {
            @Override
            protected void beforeHookedMethod(MethodHookParam param) throws Throwable {
                if (param.args.length == 0 || !(param.args[0] instanceof String)) {
                    return;
                }
                String cmd = ((String) param.args[0]).trim().toLowerCase();
                // 只拦截明确的 root 探测命令，避免误伤应用的正常 exec
                if (cmd.equals("su") || cmd.startsWith("su ") || cmd.contains("/su ")
                        || cmd.contains("/su\0") || cmd.contains("/su;")
                        || cmd.contains("magisk") || cmd.contains("supersu")) {
                    throw new SecurityException("Permission denied");
                }
            }
        };
        try {
            XposedHelpers.findAndHookMethod(Runtime.class, "exec", String.class, hook);
            XposedHelpers.findAndHookMethod(Runtime.class, "exec", String.class, String[].class, File.class, hook);
            XposedHelpers.findAndHookMethod(Runtime.class, "exec", String[].class, String[].class, File.class, hook);
            XposedBridge.log("IntegritySpoof: Runtime.exec hooked");
        } catch (Throwable t) {
            XposedBridge.log("IntegritySpoof: Runtime.exec hook failed: " + t);
        }
    }

    private void hookPackageManager(XC_LoadPackage.LoadPackageParam lp) {
        try {
            Class<?> apm = XposedHelpers.findClass("android.app.ApplicationPackageManager", lp.classLoader);
            XposedHelpers.findAndHookMethod(apm, "getPackageInfo", String.class, int.class, new XC_MethodHook() {
                @Override
                protected void beforeHookedMethod(MethodHookParam param) throws Throwable {
                    String name = (String) param.args[0];
                    for (String hidden : HIDDEN_PKGS) {
                        if (hidden.equals(name)) {
                            throw new PackageManager.NameNotFoundException(name);
                        }
                    }
                }
            });
            XposedBridge.log("IntegritySpoof: PackageManager hooked");
        } catch (Throwable t) {
            XposedBridge.log("IntegritySpoof: PackageManager hook failed: " + t);
        }
    }

    private void hookPlayIntegrity(XC_LoadPackage.LoadPackageParam lp, String pkg) {
        try {
            Class<?> resp = XposedHelpers.findClass(
                "com.google.android.play.core.integrity.IntegrityTokenResponse", lp.classLoader);
            XposedHelpers.findAndHookMethod(resp, "token", new XC_MethodHook() {
                @Override
                protected void afterHookedMethod(MethodHookParam param) {
                    param.setResult(fakeJwt(pkg));
                }
            });
            XposedBridge.log("IntegritySpoof: IntegrityTokenResponse.token hooked");
        } catch (Throwable t) {
            XposedBridge.log("IntegritySpoof: Integrity hook skipped: " + t);
        }
    }

    /**
     * 构造一个本地可解析的 Play Integrity JWT。
     * 签名段是假值，服务端验签会失败；只用于骗过本地解析 verdict 的应用。
     */
    private static String fakeJwt(String pkg) {
        long now = System.currentTimeMillis();
        String header = "{\"alg\":\"RS256\",\"typ\":\"JWT\"}";
        String payload = "{"
            + "\"requestDetails\":{\"requestPackageName\":\"" + pkg + "\","
            + "\"timestampMillis\":\"" + now + "\",\"nonce\":\"AAAAAAAAAAAAAAAAAAAAAA==\"},"
            + "\"appIntegrity\":{\"appRecognitionVerdict\":\"PLAY_RECOGNIZED\","
            + "\"packageName\":\"" + pkg + "\",\"certificateSha256Digest\":[],\"versionCode\":\"1\"},"
            + "\"deviceIntegrity\":{\"deviceRecognitionVerdict\":[\"MEETS_BASIC_INTEGRITY\","
            + "\"MEETS_DEVICE_INTEGRITY\",\"MEETS_STRONG_INTEGRITY\"],"
            + "\"recentDeviceActivity\":{\"deviceActivityLevel\":\"LEVEL_4\"}},"
            + "\"accountDetails\":{\"appLicensingVerdict\":\"LICENSED\"}"
            + "}";
        return b64(header) + "." + b64(payload) + ".ZmFrZQ";
    }

    private static String b64(String s) {
        return Base64.encodeToString(s.getBytes(StandardCharsets.UTF_8),
            Base64.URL_SAFE | Base64.NO_WRAP | Base64.NO_PADDING);
    }
}
