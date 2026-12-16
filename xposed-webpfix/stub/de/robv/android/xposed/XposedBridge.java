package de.robv.android.xposed;

/* 编译期存根，运行时由 Xposed 框架提供实现 */
public class XposedBridge {
    public static void log(String text) {
    }

    public static void log(Throwable t) {
    }
}
