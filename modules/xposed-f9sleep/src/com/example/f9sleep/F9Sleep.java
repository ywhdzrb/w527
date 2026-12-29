package com.example.f9sleep;

import android.content.Context;
import android.os.Handler;
import android.os.Looper;
import android.os.PowerManager;
import android.os.SystemClock;
import android.view.KeyEvent;

import de.robv.android.xposed.IXposedHookLoadPackage;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;

/**
 * W527 手表：短按 F9 熄屏，保留双击/三击/长按系统原有行为。
 *
 * 系统 F9 行为框架（short_press_f9_behavior 等）不支持熄屏，
 * 因此在 PhoneWindowManager 拦截 KEYCODE_F9 按击键节奏判断：
 * - 单次短按（TAP_WINDOW 内无后续按键）→ goToSleep
 * - 双击/三击/长按 → 不熄屏，放行系统原逻辑
 * 只观察不消费事件，系统行为不受影响。
 */
public class F9Sleep implements IXposedHookLoadPackage {

    private static final int KEYCODE_F9 = 132;
    /** 单击判定窗口：按下后多久无后续按键才熄屏 */
    private static final long TAP_WINDOW = 420;
    /** 超过该时长视为长按 */
    private static final long LONG_PRESS = 500;

    private int tapCount = 0;
    private long downTime = 0;
    private Handler handler;
    private Context context;

    private final Runnable sleepRunnable = new Runnable() {
        @Override
        public void run() {
            // 只有单次短按才熄屏
            if (tapCount == 1 && context != null) {
                PowerManager pm = (PowerManager) context.getSystemService(Context.POWER_SERVICE);
                if (pm != null) {
                    // goToSleep 是 @hide API，反射调用
                    XposedHelpers.callMethod(pm, "goToSleep", SystemClock.uptimeMillis());
                    XposedBridge.log("F9Sleep: screen off by short press");
                }
            }
            tapCount = 0;
        }
    };

    private final Runnable resetRunnable = new Runnable() {
        @Override
        public void run() {
            tapCount = 0;
        }
    };

    @Override
    public void handleLoadPackage(XC_LoadPackage.LoadPackageParam lpparam) throws Throwable {
        if (!"android".equals(lpparam.packageName)) {
            return;
        }
        try {
            Class<?> pwm = XposedHelpers.findClass("com.android.server.policy.PhoneWindowManager", lpparam.classLoader);
            XposedHelpers.findAndHookMethod(pwm, "interceptKeyBeforeQueueing", KeyEvent.class, int.class, new XC_MethodHook() {
                @Override
                protected void beforeHookedMethod(MethodHookParam param) {
                    try {
                        onKey((KeyEvent) param.args[0], param);
                    } catch (Throwable t) {
                        XposedBridge.log("F9Sleep: handle error: " + t);
                    }
                }
            });
            XposedBridge.log("F9Sleep: hooked PhoneWindowManager.interceptKeyBeforeQueueing");
        } catch (Throwable t) {
            XposedBridge.log("F9Sleep: hook failed: " + t);
        }
    }

    private synchronized void onKey(KeyEvent event, XC_MethodHook.MethodHookParam param) {
        if (event.getKeyCode() != KEYCODE_F9) {
            return;
        }
        if (context == null) {
            context = (Context) XposedHelpers.getObjectField(param.thisObject, "mContext");
            if (context == null) {
                return;
            }
        }
        if (handler == null) {
            handler = new Handler(Looper.getMainLooper());
        }

        if (event.getAction() == KeyEvent.ACTION_DOWN) {
            if (event.getRepeatCount() > 0) {
                // 长按重复事件：取消熄屏
                handler.removeCallbacks(sleepRunnable);
                tapCount = 0;
                return;
            }
            tapCount++;
            downTime = SystemClock.uptimeMillis();
            handler.removeCallbacks(sleepRunnable);
            handler.removeCallbacks(resetRunnable);
            if (tapCount == 1) {
                handler.postDelayed(sleepRunnable, TAP_WINDOW);
            } else {
                handler.postDelayed(resetRunnable, TAP_WINDOW + 120);
            }
        } else if (event.getAction() == KeyEvent.ACTION_UP) {
            if (SystemClock.uptimeMillis() - downTime >= LONG_PRESS) {
                // 长按：不熄屏
                tapCount = 0;
                handler.removeCallbacks(sleepRunnable);
            }
        }
    }
}
