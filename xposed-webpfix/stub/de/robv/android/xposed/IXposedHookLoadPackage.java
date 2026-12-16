package de.robv.android.xposed;

import de.robv.android.xposed.callbacks.XC_LoadPackage;

/* 编译期存根 */
public interface IXposedHookLoadPackage {
    void handleLoadPackage(XC_LoadPackage.LoadPackageParam lpparam) throws Throwable;
}
