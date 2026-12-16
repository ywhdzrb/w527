package com.example.imefix;

import android.app.Activity;
import android.content.Context;
import android.os.Handler;
import android.os.Looper;
import android.os.PowerManager;
import android.os.SystemClock;
import android.view.KeyEvent;
import android.app.Dialog;
import android.content.Context;
import android.content.ContextWrapper;
import android.graphics.drawable.ColorDrawable;
import android.net.ConnectivityManager;
import android.net.Network;
import android.net.NetworkInfo;
import android.view.View;
import android.view.ViewGroup;
import android.view.Gravity;
import android.view.Window;
import android.view.inputmethod.InputConnection;
import android.view.WindowManager;
import android.widget.Button;
import android.widget.EditText;
import android.widget.LinearLayout;
import android.widget.TextView;

import java.util.Collections;
import java.util.Set;
import java.util.WeakHashMap;

import de.robv.android.xposed.IXposedHookLoadPackage;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;

/**
 * W527 手表上的输入体验修复模块。
 *
 * 1. 讯飞输入法：伪造 ConnectivityManager 网络状态。手表内核 WiFi 未适配
 *    （WCN 驱动与 vendor 模块 ABI 不一致），通过 adb reverse 代理联网时系统
 *    没有默认网络，讯飞语音会判定「无网络」拒绝启动，这里伪装成已连接。
 * 2. 所有应用：长按任意输入框弹出全屏编辑面板，编辑完点「完成」回填。
 *    手表屏幕 408x502，系统输入框普遍很小，全屏编辑解决可视区域不足。
 */
public class IMEFix implements IXposedHookLoadPackage {

    private static final String PKG_IFLYTEK = "com.iflytek.inputmethod";

    /** 全屏编辑面板自己的输入框，避免长按递归触发 */
    private static final Set<EditText> OWN_EDITORS =
            Collections.newSetFromMap(new WeakHashMap<EditText, Boolean>());

    /** 最近创建的输入连接（onCreateInputConnection 时记录） */
    private static final java.util.Map<View, InputConnection> INPUT_IC =
            Collections.synchronizedMap(new WeakHashMap<View, InputConnection>());
    /** 最近一次 showSoftInput 的目标 View */
    private static volatile View sInputTarget;
    private static long sLpDownTime;
    private static float sLpDownX, sLpDownY;

    @Override
    public void handleLoadPackage(XC_LoadPackage.LoadPackageParam lpparam) throws Throwable {
        if (PKG_IFLYTEK.equals(lpparam.packageName)) {
            hookImeNetwork();
            hookImeFullscreen(lpparam);
            hookImeInputDiag(lpparam);
        }
        // system_server 才有 PhoneWindowManager，按类探测（不依赖包名）
        try {
            XposedHelpers.findClass("com.android.server.policy.PhoneWindowManager", lpparam.classLoader);
            XposedBridge.log("IMEFix: system_server found pkg=" + lpparam.packageName + " proc=" + lpparam.processName);
            hookF9Sleep(lpparam);
        } catch (Throwable ignored) {
            // 普通应用没有 PhoneWindowManager，静默跳过
        }
        hookFullscreenEditor();
    }

    /** F9 短按熄屏状态 */
    private static Handler sF9Handler;
    private static int sF9TapCount;
    private static long sF9DownTime;
    private static boolean sF9Down;
    private static Context sSystemContext;

    private static final Runnable F9_SLEEP = new Runnable() {
        @Override
        public void run() {
            if (sF9TapCount == 1 && !sF9Down && sSystemContext != null) {
                try {
                    PowerManager pm = (PowerManager) sSystemContext.getSystemService(Context.POWER_SERVICE);
                    if (pm != null) {
                        // goToSleep 是 @hide API
                        XposedHelpers.callMethod(pm, "goToSleep", SystemClock.uptimeMillis());
                        XposedBridge.log("IMEFix: F9 short press -> sleep");
                    }
                } catch (Throwable t) {
                    XposedBridge.log("IMEFix: F9 sleep failed: " + t);
                }
            }
            sF9TapCount = 0;
        }
    };

    private static final Runnable F9_RESET = new Runnable() {
        @Override
        public void run() {
            sF9TapCount = 0;
        }
    };

    /** 短按 F9（KEYCODE_F9）熄屏；双击/三击/长按放行系统原行为 */
    private static void hookF9Sleep(final XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            Class<?> pwm = XposedHelpers.findClass("com.android.server.policy.PhoneWindowManager", lpparam.classLoader);
            XposedHelpers.findAndHookMethod(pwm, "interceptKeyBeforeQueueing", KeyEvent.class, int.class, new XC_MethodHook() {
                @Override
                protected void beforeHookedMethod(MethodHookParam param) {
                    try {
                        onF9Key((KeyEvent) param.args[0], param);
                    } catch (Throwable t) {
                        XposedBridge.log("IMEFix: F9 key error: " + t);
                    }
                }
            });
            XposedBridge.log("IMEFix: hooked PhoneWindowManager (F9 short press sleep)");
        } catch (Throwable t) {
            XposedBridge.log("IMEFix: F9 hook failed: " + t);
        }
    }

    /** F9 的 Android keycode：DW 映射为 139（MENU），保留 132 兼容 */
    private static final int KEYCODE_F9 = 139;

    private static synchronized void onF9Key(KeyEvent event, XC_MethodHook.MethodHookParam param) {
        int kc = event.getKeyCode();
        if (kc != KEYCODE_F9 && kc != 132) {
            return;
        }
        if (sSystemContext == null) {
            sSystemContext = (Context) XposedHelpers.getObjectField(param.thisObject, "mContext");
            if (sSystemContext == null) {
                return;
            }
        }
        if (sF9Handler == null) {
            sF9Handler = new Handler(Looper.getMainLooper());
        }
        if (event.getAction() == KeyEvent.ACTION_DOWN) {
            if (event.getRepeatCount() > 0) {
                // 长按重复事件，取消熄屏
                sF9Handler.removeCallbacks(F9_SLEEP);
                sF9TapCount = 0;
                return;
            }
            sF9TapCount++;
            sF9Down = true;
            sF9DownTime = SystemClock.uptimeMillis();
            sF9Handler.removeCallbacks(F9_SLEEP);
            sF9Handler.removeCallbacks(F9_RESET);
            if (sF9TapCount == 1) {
                sF9Handler.postDelayed(F9_SLEEP, 420);
            } else {
                sF9Handler.postDelayed(F9_RESET, 540);
            }
        } else if (event.getAction() == KeyEvent.ACTION_UP) {
            sF9Down = false;
            if (SystemClock.uptimeMillis() - sF9DownTime >= 500) {
                sF9TapCount = 0;
                sF9Handler.removeCallbacks(F9_SLEEP);
            }
        }
    }

    /** 讯飞语音的网络状态伪装 */
    private static void hookImeNetwork() {
        XposedBridge.log("IMEFix: hook iFlytek network");
        XposedHelpers.findAndHookMethod(ConnectivityManager.class, "getActiveNetworkInfo",
            new XC_MethodHook() {
                @Override
                protected void afterHookedMethod(MethodHookParam param) {
                    NetworkInfo real = (NetworkInfo) param.getResult();
                    if (real != null && real.isConnected()) {
                        return;
                    }
                    NetworkInfo fake = fakeNetworkInfo(ConnectivityManager.TYPE_WIFI);
                    if (fake != null) {
                        param.setResult(fake);
                    }
                }
            });

        XposedHelpers.findAndHookMethod(ConnectivityManager.class, "getNetworkInfo", int.class,
            new XC_MethodHook() {
                @Override
                protected void afterHookedMethod(MethodHookParam param) {
                    NetworkInfo real = (NetworkInfo) param.getResult();
                    if (real != null && real.isConnected()) {
                        return;
                    }
                    int type = (Integer) param.args[0];
                    NetworkInfo fake = fakeNetworkInfo(type);
                    if (fake != null) {
                        param.setResult(fake);
                    }
                }
            });

        XposedHelpers.findAndHookMethod(ConnectivityManager.class, "getActiveNetwork",
            new XC_MethodHook() {
                @Override
                protected void afterHookedMethod(MethodHookParam param) {
                    if (param.getResult() != null) {
                        return;
                    }
                    Network fake = fakeNetwork();
                    if (fake != null) {
                        param.setResult(fake);
                    }
                }
            });
    }

    private static long sDownTime = 0L;

    /** 强制讯飞输入法进入全屏编辑模式（任何应用下） */
    private static void hookImeFullscreen(XC_LoadPackage.LoadPackageParam lpparam) {
        XC_MethodHook forceFullscreen = new XC_MethodHook() {
            @Override
            protected void beforeHookedMethod(MethodHookParam param) {
                XposedBridge.log("IMEFix: onEvaluateFullscreenMode called");
                param.setResult(true);
            }
        };
        try {
            Class<?> flyIme = XposedHelpers.findClass("com.iflytek.inputmethod.FlyIME", lpparam.classLoader);
            XposedHelpers.findAndHookMethod(flyIme, "onEvaluateFullscreenMode", forceFullscreen);
            XposedBridge.log("IMEFix: hooked FlyIME.onEvaluateFullscreenMode");
        } catch (Throwable t) {
            XposedBridge.log("IMEFix: FlyIME fullscreen hook failed: " + t);
            try {
                XposedHelpers.findAndHookMethod(android.inputmethodservice.InputMethodService.class,
                        "onEvaluateFullscreenMode", forceFullscreen);
                XposedBridge.log("IMEFix: hooked InputMethodService.onEvaluateFullscreenMode");
            } catch (Throwable t2) {
                XposedBridge.log("IMEFix: IME fullscreen fallback failed: " + t2);
            }
        }
        // 讯飞 16.x 的内部布局决策：ImeInner.onEvaluateFullscreenMode(Z)Z
        XC_MethodHook forceFsArg = new XC_MethodHook() {
            @Override
            protected void beforeHookedMethod(MethodHookParam param) {
                param.setResult(true);
            }
        };
        try {
            Class<?> imeInner = XposedHelpers.findClass("com.iflytek.inputmethod.kms.ImeInner", lpparam.classLoader);
            XposedHelpers.findAndHookMethod(imeInner, "onEvaluateFullscreenMode", boolean.class, forceFsArg);
            XposedBridge.log("IMEFix: hooked ImeInner.onEvaluateFullscreenMode");
        } catch (Throwable t) {
            XposedBridge.log("IMEFix: ImeInner hook failed: " + t);
        }
        try {
            Class<?> kms = XposedHelpers.findClass("com.iflytek.inputmethod.kms.KeyboardManagerService", lpparam.classLoader);
            XposedHelpers.findAndHookMethod(kms, "onEvaluateFullscreenMode", boolean.class, forceFsArg);
            XposedBridge.log("IMEFix: hooked KeyboardManagerService.onEvaluateFullscreenMode");
        } catch (Throwable t) {
            XposedBridge.log("IMEFix: KeyboardManagerService hook failed: " + t);
        }
    }

    /**
     * 通用全屏监视：任何能输入的 View（WebView、自定义 View 等，非 EditText）
     * 长按后弹全屏面板放大显示当前输入内容；面板不抢输入法焦点，
     * 键盘输入仍直通原输入框，面板轮询输入连接实时同步。
     */
    /**
     * 通用全屏回显：任何能输入的 View（WebView、自定义 View 等，非 EditText）
     * 聚焦时给 EditorInfo 打 0x80000000 标记，讯飞据此走普通键盘；
     * App 侧自动弹全屏回显层，轮询输入连接同步全文与光标。
     */


    /** 讯飞侧：调整 EditorInfo（WebView 标记→普通键盘；其余→强制全屏提取） */
    private static void hookImeInputDiag(XC_LoadPackage.LoadPackageParam lpparam) {
        try {
            XposedHelpers.findAndHookMethod(
                "android.inputmethodservice.InputMethodService", lpparam.classLoader,
                "onStartInput", android.view.inputmethod.EditorInfo.class, boolean.class,
                new XC_MethodHook() {
                    @Override
                    protected void beforeHookedMethod(MethodHookParam param) {
                        try {
                            android.view.inputmethod.EditorInfo ei =
                                (android.view.inputmethod.EditorInfo) param.args[0];
                            if (ei != null) {
                                // 使用系统原生全屏提取（Extract Mode）
                                ei.imeOptions &= ~android.view.inputmethod.EditorInfo.IME_FLAG_NO_FULLSCREEN;
                                ei.imeOptions &= ~android.view.inputmethod.EditorInfo.IME_FLAG_NO_EXTRACT_UI;
                            }
                        } catch (Throwable ignored) {
                        }
                    }

                    @Override
                    protected void afterHookedMethod(MethodHookParam param) {
                        try {
                            android.inputmethodservice.InputMethodService svc =
                                (android.inputmethodservice.InputMethodService) param.thisObject;
                            android.view.inputmethod.InputConnection ic = svc.getCurrentInputConnection();
                            if (ic != null) {
                                XposedBridge.log("IMEFix: IC runtime = " + ic.getClass().getName());
                                for (java.lang.reflect.Field f : ic.getClass().getDeclaredFields()) {
                                    try {
                                        f.setAccessible(true);
                                        Object v = f.get(ic);
                                        XposedBridge.log("IMEFix:   field " + f.getName()
                                            + " = " + (v == null ? "null" : v.getClass().getName()));
                                    } catch (Throwable ignored) {
                                    }
                                }
                            }
                            importExtractText(svc);
                        } catch (Throwable ignored) {
                        }
                    }
                });
            XposedBridge.log("IMEFix: onStartInput diag installed");
        } catch (Throwable t) {
            XposedBridge.log("IMEFix: onStartInput diag failed: " + t);
        }

        // 缓存 IME 正在组合的文本（语音识别中间结果），供提取区显示
        try {
            XposedHelpers.findAndHookMethod(
                "com.android.internal.view.InputConnectionWrapper", null,
                "setComposingText", CharSequence.class, int.class,
                new XC_MethodHook() {
                    @Override
                    protected void beforeHookedMethod(MethodHookParam param) {
                        try {
                            CharSequence t = (CharSequence) param.args[0];
                            sComposingText = t == null ? "" : t.toString();
                            XposedBridge.log("IMEFix: composing=[" + sComposingText + "]");
                        } catch (Throwable ignored) {
                        }
                    }
                });
            XposedBridge.log("IMEFix: composing hook installed");
        } catch (Throwable t) {
            XposedBridge.log("IMEFix: composing hook failed: " + t);
        }

        // 全方法诊断：打印讯飞对 InputConnection 的每一次调用
        try {
            Class<?> icw = XposedHelpers.findClass(
                "com.android.internal.view.InputConnectionWrapper", null);
            int hooked = 0;
            for (java.lang.reflect.Method m : icw.getDeclaredMethods()) {
                final String name = m.getName();
                if (!(name.startsWith("set") || name.startsWith("commit")
                        || name.startsWith("delete") || name.startsWith("send")
                        || name.startsWith("replace") || name.startsWith("finish")
                        || name.startsWith("perform") || name.startsWith("begin")
                        || name.startsWith("end"))) {
                    continue;
                }
                if (java.lang.reflect.Modifier.isStatic(m.getModifiers())) {
                    continue;
                }
                try {
                    final java.lang.reflect.Method mm = m;
                    XposedBridge.hookMethod(m, new XC_MethodHook() {
                        @Override
                        protected void beforeHookedMethod(MethodHookParam param) {
                            try {
                                StringBuilder sb = new StringBuilder("IC " + name + "(");
                                if (param.args != null) {
                                    for (Object a : param.args) {
                                        sb.append(a).append(";");
                                    }
                                }
                                sb.append(")");
                                XposedBridge.log("IMEFix: " + sb);
                            } catch (Throwable ignored) {
                            }
                        }
                    });
                    hooked++;
                } catch (Throwable ignored) {
                }
            }
            XposedBridge.log("IMEFix: IC methods hooked = " + hooked);
        } catch (Throwable t) {
            XposedBridge.log("IMEFix: IC diag failed: " + t);
        }

        // AIDL 层：讯飞文字输入走 Binder 代理，绕过 Java 包装
        try {
            XposedHelpers.findAndHookMethod(
                "com.android.internal.view.IInputConnection$Stub$Proxy", null,
                "setComposingText", CharSequence.class, int.class,
                new XC_MethodHook() {
                    @Override
                    protected void beforeHookedMethod(MethodHookParam param) {
                        try {
                            CharSequence t = (CharSequence) param.args[0];
                            sComposingText = t == null ? "" : t.toString();
                            XposedBridge.log("IMEFix: AIDL composing=[" + sComposingText + "]");
                        } catch (Throwable ignored) {
                        }
                    }
                });
            XposedBridge.log("IMEFix: AIDL composing hook installed");
        } catch (Throwable t) {
            XposedBridge.log("IMEFix: AIDL composing hook failed: " + t);
        }
        try {
            XposedHelpers.findAndHookMethod(
                "com.android.internal.view.IInputConnection$Stub$Proxy", null,
                "commitText", CharSequence.class, int.class,
                new XC_MethodHook() {
                    @Override
                    protected void beforeHookedMethod(MethodHookParam param) {
                        sComposingText = "";
                    }
                });
        } catch (Throwable ignored) {
        }
        try {
            XposedHelpers.findAndHookMethod(
                "com.android.internal.view.InputConnectionWrapper", null,
                "finishComposingText",
                new XC_MethodHook() {
                    @Override
                    protected void beforeHookedMethod(MethodHookParam param) {
                        sComposingText = "";
                    }
                });
        } catch (Throwable ignored) {
        }
        try {
            XposedHelpers.findAndHookMethod(
                "com.android.internal.view.InputConnectionWrapper", null,
                "commitText", CharSequence.class, int.class,
                new XC_MethodHook() {
                    @Override
                    protected void beforeHookedMethod(MethodHookParam param) {
                        sComposingText = "";
                    }
                });
        } catch (Throwable ignored) {
        }
    }

    private static volatile String sComposingText = "";

    /**
     * 原生提取区文本导入：提取模式启动时，系统 ExtractEditText 的初始内容
     * 来自 App 的 getExtractedText——WebView 等返回 null 导致空白。
     * 这里直接从输入连接读全文，灌进系统 ExtractEditText（android.R.id.inputExtractEditText），
     * UI/光标/选区/完成按钮均为系统原生组件。
     */
    private static String sLastExtract = null;

    private static android.widget.EditText sExtractEdit;
    private static volatile boolean sUpdatingExtract = false;

    /**
     * 提取区同步（双向）：
     * - 用户点提取区编辑（删除/修改）→ TextWatcher 把内容同步回输入连接（WebView 等）
     * - 键盘输入/退格作用于原输入框 → 轮询输入连接更新提取区
     * - 提取区获得焦点时轮询暂停，避免覆盖用户编辑
     */
    private static void importExtractText(final android.inputmethodservice.InputMethodService svc) {
        final android.os.Handler h = new android.os.Handler(android.os.Looper.getMainLooper());
        h.postDelayed(new Runnable() {
            @Override
            public void run() {
                try {
                    android.view.View decor = svc.getWindow().getWindow().getDecorView();
                    android.view.View v = decor.findViewById(android.R.id.inputExtractEditText);
                    if (!(v instanceof android.widget.EditText) || !v.isShown()) {
                        return;
                    }
                    final android.widget.EditText et = (android.widget.EditText) v;
                    // 首次绑定：挂 TextWatcher（用户编辑 → 回写输入连接）
                    if (sExtractEdit != et) {
                        sExtractEdit = et;
                        sLastExtract = null;
                        et.addTextChangedListener(new android.text.TextWatcher() {
                            @Override
                            public void beforeTextChanged(CharSequence s, int start, int count, int after) {
                            }

                            @Override
                            public void onTextChanged(CharSequence s, int start, int before, int count) {
                            }

                            @Override
                            public void afterTextChanged(android.text.Editable s) {
                                if (sUpdatingExtract) {
                                    return;
                                }
                                try {
                                    if (!et.isFocused()) {
                                        return;
                                    }
                                    android.view.inputmethod.InputConnection ic =
                                        svc.getCurrentInputConnection();
                                    if (ic == null) {
                                        return;
                                    }
                                    String newText = s == null ? "" : s.toString();
                                    ic.beginBatchEdit();
                                    ic.deleteSurroundingText(10000, 10000);
                                    ic.commitText(newText, 1);
                                    ic.endBatchEdit();
                                    sLastExtract = newText;
                                } catch (Throwable ignored) {
                                }
                            }
                        });
                        XposedBridge.log("IMEFix: extract watcher attached");
                    }
                    android.view.inputmethod.InputConnection ic = svc.getCurrentInputConnection();
                    if (ic != null) {
                        CharSequence b = ic.getTextBeforeCursor(10000, 0);
                        CharSequence a = ic.getTextAfterCursor(10000, 0);
                        String composing = "";
                        try {
                            java.lang.reflect.Field f = android.inputmethodservice.InputMethodService.class
                                .getDeclaredField("mComposing");
                            f.setAccessible(true);
                            Object mv = f.get(svc);
                            if (mv != null) {
                                composing = mv.toString();
                            }
                        } catch (Throwable ignored) {
                        }
                        int cursor = (b == null ? 0 : b.length()) + composing.length();
                        String full = (b == null ? "" : b.toString())
                            + composing
                            + (a == null ? "" : a.toString());
                        if (!full.equals(sLastExtract)) {
                            sLastExtract = full;
                            sUpdatingExtract = true;
                            try {
                                et.setText(full);
                                et.setSelection(Math.min(cursor, et.getText().length()));
                            } finally {
                                sUpdatingExtract = false;
                            }
                        }
                    }
                } catch (Throwable ignored) {
                }
                h.postDelayed(this, 80);
            }
        }, 400);
    }






    /** 用游标前后文本拼 ExtractedText，供系统全屏提取区显示（含语音组合文本） */


    /** 长按输入框（>600ms）弹全屏编辑 */
    private static void hookFullscreenEditor() {
        XposedBridge.log("IMEFix: hook EditText.onTouchEvent");
        XposedHelpers.findAndHookMethod(android.widget.TextView.class, "onTouchEvent",
            android.view.MotionEvent.class, new XC_MethodHook() {
                @Override
                protected void beforeHookedMethod(MethodHookParam param) {
                    if (!(param.thisObject instanceof EditText)) {
                        return;
                    }
                    EditText target = (EditText) param.thisObject;
                    if (OWN_EDITORS.contains(target)) {
                        return;
                    }
                    android.view.MotionEvent ev = (android.view.MotionEvent) param.args[0];
                    int action = ev.getActionMasked();
                    if (action == android.view.MotionEvent.ACTION_DOWN) {
                        sDownTime = android.os.SystemClock.uptimeMillis();
                    } else if (action == android.view.MotionEvent.ACTION_UP) {
                        long held = android.os.SystemClock.uptimeMillis() - sDownTime;
                        if (held >= 600) {
                            XposedBridge.log("IMEFix: longpress " + held + "ms");
                            try {
                                showEditor(target);
                                param.setResult(true);
                            } catch (Throwable t) {
                                XposedBridge.log("IMEFix: fullscreen editor failed: " + t);
                            }
                        }
                    }
                }
            });
    }

    /** 构建并显示全屏编辑对话框，完成后回填到原输入框 */
    private static void showEditor(final EditText target) {
        Context ctx = target.getContext();
        Activity activity = findActivity(ctx);
        final Context uiCtx = activity != null ? activity : ctx;

        final Dialog dialog = new Dialog(uiCtx, android.R.style.Theme_Material_Dialog_NoActionBar);
        dialog.setCanceledOnTouchOutside(true);

        LinearLayout root = new LinearLayout(uiCtx);
        root.setOrientation(LinearLayout.VERTICAL);
        root.setBackgroundColor(0xFF1B1B1F);
        int pad = Math.round(16 * uiCtx.getResources().getDisplayMetrics().density);
        root.setPadding(pad, pad, pad, pad);

        TextView title = new TextView(uiCtx);
        title.setText("全屏编辑");
        title.setTextColor(0xFF9E9E9E);
        title.setTextSize(12);
        root.addView(title, new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT));

        final EditText input = new EditText(uiCtx);
        OWN_EDITORS.add(input);
        input.setText(target.getText());
        int len = input.getText() == null ? 0 : input.getText().length();
        input.setSelection(len);
        input.setInputType(target.getInputType() == 0
                ? android.text.InputType.TYPE_CLASS_TEXT
                : target.getInputType());
        input.setTextColor(0xFFFFFFFF);
        input.setTextSize(18);
        input.setGravity(target.getGravity());
        input.setBackgroundColor(0xFF2A2A30);
        input.setPadding(pad, pad, pad, pad);
        LinearLayout.LayoutParams inputLp = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, 0, 1f);
        inputLp.topMargin = pad;
        root.addView(input, inputLp);

        LinearLayout bar = new LinearLayout(uiCtx);
        bar.setOrientation(LinearLayout.HORIZONTAL);
        LinearLayout.LayoutParams barLp = new LinearLayout.LayoutParams(
                ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT);
        barLp.topMargin = pad;

        Button cancel = new Button(uiCtx);
        cancel.setText("取消");
        Button ok = new Button(uiCtx);
        ok.setText("完成");
        LinearLayout.LayoutParams btnLp = new LinearLayout.LayoutParams(0,
                ViewGroup.LayoutParams.WRAP_CONTENT, 1f);
        bar.addView(cancel, btnLp);
        bar.addView(ok, new LinearLayout.LayoutParams(btnLp));
        root.addView(bar, barLp);

        cancel.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                dialog.dismiss();
            }
        });
        ok.setOnClickListener(new View.OnClickListener() {
            @Override
            public void onClick(View v) {
                target.setText(input.getText());
                target.setSelection(target.getText() == null ? 0 : target.getText().length());
                dialog.dismiss();
            }
        });

        dialog.setContentView(root);
        dialog.show();
        if (dialog.getWindow() != null) {
            dialog.getWindow().setLayout(ViewGroup.LayoutParams.MATCH_PARENT,
                    ViewGroup.LayoutParams.MATCH_PARENT);
            dialog.getWindow().setBackgroundDrawable(new ColorDrawable(0xFF1B1B1F));
            dialog.getWindow().setSoftInputMode(
                    WindowManager.LayoutParams.SOFT_INPUT_STATE_ALWAYS_VISIBLE
                            | WindowManager.LayoutParams.SOFT_INPUT_ADJUST_RESIZE);
        }
        input.requestFocus();
    }

    private static Activity findActivity(Context ctx) {
        while (ctx instanceof ContextWrapper) {
            if (ctx instanceof Activity) {
                return (Activity) ctx;
            }
            ctx = ((ContextWrapper) ctx).getBaseContext();
        }
        return null;
    }

    private static NetworkInfo fakeNetworkInfo(int type) {
        try {
            String typeName = type == ConnectivityManager.TYPE_WIFI ? "WIFI" : "MOBILE";
            NetworkInfo ni = (NetworkInfo) XposedHelpers.newInstance(NetworkInfo.class,
                    type, 0, typeName, "");
            // 部分 ROM 没有 setState，直接写私有字段
            XposedHelpers.setObjectField(ni, "mState", NetworkInfo.State.CONNECTED);
            XposedHelpers.setObjectField(ni, "mDetailedState", NetworkInfo.DetailedState.CONNECTED);
            return ni;
        } catch (Throwable t) {
            XposedBridge.log("IMEFix: fake NetworkInfo failed: " + t);
            return null;
        }
    }

    private static Network fakeNetwork() {
        try {
            return (Network) XposedHelpers.newInstance(Network.class, 1);
        } catch (Throwable t) {
            XposedBridge.log("IMEFix: fake Network failed: " + t);
            return null;
        }
    }
}
