package com.example.noswipe;

import de.robv.android.xposed.IXposedHookLoadPackage;
import de.robv.android.xposed.XC_MethodHook;
import de.robv.android.xposed.XposedBridge;
import de.robv.android.xposed.XposedHelpers;
import de.robv.android.xposed.callbacks.XC_LoadPackage;

/**
 * 禁用 W527 手表的「底部上滑」手势（QuickStep 上滑回桌面）。
 *
 * 手势链条（SystemUI）：
 *   QuickStepController → NavigationBarView.isQuickStepSwipeUpEnabled()
 *     → OverviewProxyService.shouldShowSwipeUpUI()
 * 两处都 hook 为 false，上滑不再触发 QuickStep。
 */
public class NoSwipe implements IXposedHookLoadPackage {

    @Override
    public void handleLoadPackage(XC_LoadPackage.LoadPackageParam lpparam) throws Throwable {
        if (!"com.android.systemui".equals(lpparam.packageName)) return;

        XC_MethodHook no = new XC_MethodHook() {
            @Override
            protected void beforeHookedMethod(MethodHookParam param) {
                param.setResult(false);
            }
        };

        try {
            Class<?> ops = XposedHelpers.findClass("com.android.systemui.OverviewProxyService", lpparam.classLoader);
            XposedHelpers.findAndHookMethod(ops, "shouldShowSwipeUpUI", no);
            XposedBridge.log("NoSwipe: hooked OverviewProxyService.shouldShowSwipeUpUI");
        } catch (Throwable t) {
            XposedBridge.log("NoSwipe: OverviewProxyService hook failed: " + t);
        }

        try {
            Class<?> nav = XposedHelpers.findClass("com.android.systemui.statusbar.phone.NavigationBarView", lpparam.classLoader);
            XposedHelpers.findAndHookMethod(nav, "isQuickStepSwipeUpEnabled", no);
            XposedBridge.log("NoSwipe: hooked NavigationBarView.isQuickStepSwipeUpEnabled");
        } catch (Throwable t) {
            XposedBridge.log("NoSwipe: NavigationBarView hook failed: " + t);
        }

        // 核心：EdgeGestureController 的边缘手势（上滑 = 回桌面）
        try {
            Class<?> egc = XposedHelpers.findClass("com.android.systemui.edgegesture.EdgeGestureController", lpparam.classLoader);
            XposedHelpers.findAndHookMethod(egc, "isGestureGloballyBlocked", new XC_MethodHook() {
                @Override
                protected void beforeHookedMethod(MethodHookParam param) {
                    param.setResult(true);
                }
            });
            XposedBridge.log("NoSwipe: hooked EdgeGestureController.isGestureGloballyBlocked");
        } catch (Throwable t) {
            XposedBridge.log("NoSwipe: EdgeGestureController hook failed: " + t);
        }
    }
}
