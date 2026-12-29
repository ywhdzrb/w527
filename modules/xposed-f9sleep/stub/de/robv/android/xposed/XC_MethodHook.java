package de.robv.android.xposed;
public abstract class XC_MethodHook {
    public static final int PRIORITY_DEFAULT = 50;
    protected void beforeHookedMethod(MethodHookParam param) throws Throwable {}
    protected void afterHookedMethod(MethodHookParam param) throws Throwable {}
    public static class Unhook {
        public void unhook() {}
    }
    public static class MethodHookParam {
        public Object[] args;
        public Object thisObject;
        public java.lang.reflect.Member method;
        private Object result;
        private Throwable throwable;
        public Object getResult() { return result; }
        public void setResult(Object r) { result = r; throwable = null; }
        public Throwable getThrowable() { return throwable; }
        public void setThrowable(Throwable t) { throwable = t; result = null; }
        public boolean hasThrowable() { return throwable != null; }
    }
}
