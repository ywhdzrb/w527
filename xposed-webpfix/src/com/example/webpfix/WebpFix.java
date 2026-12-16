package com.example.webpfix;

import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Rect;

import java.io.InputStream;

import de.robv.android.xposed.IXposedHookLoadPackage;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;

/**
 * 网易云音乐手表版封面修复。
 *
 * 这个安装包裁掉了 Fresco 的 libstatic-webp.so，但 DefaultImageDecoder 在解 WebP 时
 * 固定走 WebpBitmapFactoryImpl.decodeStreamDirectly -> hookDecodeStream(..., true)
 * -> StaticWebpNativeLoader.ensure()，库不存在直接抛异常，所有封面解码失败。
 *
 * 这里把 decodeStreamDirectly 拦下来，改用系统 BitmapFactory 解码（Android 4.2+
 * 自带静态 WebP 解码），绕开缺失的 native 库。
 */
public class WebpFix implements IXposedHookLoadPackage {

    private static final String TARGET_PACKAGE = "com.netease.cloudmusic.watch";
    private static final String TARGET_CLASS = "com.facebook.webpsupport.WebpBitmapFactoryImpl";

    @Override
    public void handleLoadPackage(XC_LoadPackage.LoadPackageParam lpparam) throws Throwable {
        if (!TARGET_PACKAGE.equals(lpparam.packageName)) {
            return;
        }

        try {
            Class<?> clazz = XposedHelpers.findClass(TARGET_CLASS, lpparam.classLoader);

            XposedHelpers.findAndHookMethod(
                    clazz,
                    "decodeStreamDirectly",
                    InputStream.class,
                    Rect.class,
                    BitmapFactory.Options.class,
                    new XC_MethodHook() {
                        @Override
                        protected void beforeHookedMethod(MethodHookParam param) throws Throwable {
                            InputStream is = (InputStream) param.args[0];
                            Rect padding = (Rect) param.args[1];
                            BitmapFactory.Options opts = (BitmapFactory.Options) param.args[2];
                            try {
                                param.setResult(BitmapFactory.decodeStream(is, padding, opts));
                            } catch (Throwable t) {
                                XposedBridge.log("WebpFix: system decode failed: " + t);
                            }
                        }
                    });

            XposedBridge.log("WebpFix: hooked " + TARGET_CLASS + ".decodeStreamDirectly");
        } catch (Throwable t) {
            XposedBridge.log("WebpFix: hook failed: " + t);
        }
    }
}
