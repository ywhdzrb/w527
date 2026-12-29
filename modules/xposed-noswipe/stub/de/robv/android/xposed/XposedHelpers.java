package de.robv.android.xposed;
public class XposedHelpers {
    public static XC_MethodHook.Unhook findAndHookMethod(Class<?> c, String name, Object... args) { return null; }
    public static XC_MethodHook.Unhook findAndHookMethod(String cls, ClassLoader cl, String name, Object... args) { return null; }
    public static Object newInstance(Class<?> c, Object... args) { return null; }
    public static Object callMethod(Object obj, String name, Object... args) { return null; }
    public static Object getObjectField(Object obj, String name) { return null; }
    public static void setObjectField(Object obj, String name, Object value) {}
    public static Class<?> findClass(String name, ClassLoader cl) { return null; }
}
