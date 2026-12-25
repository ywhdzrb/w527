# WebPFix：网易云音乐手表版封面修复

给 W527 手表上的 `com.netease.cloudmusic.watch` 用的 LSPosed 模块（当前日常系统通过
**Vector 2.2**（LSPosed fork）加载；旧的 LSPosed Riru 1.9.2 已停用）。

> 文档状态（2026-12-25）：W527 日常系统当前 root 为 ReSukiSU（KernelSU），模块管理与
> 作用域在 Vector Manager 中操作；5.10 + Android 12 GSI 已真机启动过但验证暂停（设备当前
> 运行 4.14 #103），本模块未在 5.10 环境验证。

## 问题

流传的安装包把 Fresco 的 WebP 解码库 `libstatic-webp.so` 裁掉了，而网易的图片
CDN 按 URL 参数 `type=webp` 返回 WebP，解码时直接抛异常，所有封面空白：

```text
onRequestFailure: Could not find 'libstatic-webp.so'.
Looked for: [arm64-v8a, armeabi-v7a, armeabi], but only found: []
```

从 Maven 补官方 Fresco 库试过 2.6.0 / 3.1.0 / 3.4.0，全部崩（SIGSEGV 或
`JNI DETECTED ERROR: java_class == null`），因为网易封装了 `NovaImageLoader`，
so 与 Java 层是配套编译的。

## 做法

反编译定位到死结在 `WebpBitmapFactoryImpl.decodeStreamDirectly`：

```java
public Bitmap decodeStreamDirectly(InputStream is, Rect rect, Options opts) {
    return hookDecodeStream(is, rect, opts, true);   // 写死 true，必走 native
}
```

模块 hook 这个入口，直接改成系统解码（Android 4.2+ 自带静态 WebP 解码）：

```java
param.setResult(BitmapFactory.decodeStream(
        (InputStream) param.args[0],
        (Rect) param.args[1],
        (BitmapFactory.Options) param.args[2]));
```

## 构建

```bash
./build.sh
```

产物 `webpfix.apk`，签名为本地 debug key。

## 安装

```bash
adb install -r webpfix.apk
# 打开 LSPosed → 模块 → WebPFix → 启用模块 → 作用域勾选「网易云音乐」
# 重启设备（LSPosed 重新加载模块必须重启）
```

## 结构

```text
src/com/example/webpfix/WebpFix.java   模块实现
stub/de/robv/android/xposed/*          编译期 Xposed API 存根（不打进 dex）
assets/xposed_init                     入口类名
AndroidManifest.xml                    含 xposedmodule / xposedminversion meta-data
```

## 两个必须记住的坑

1. **stub 的方法签名必须和真实 API 逐字一致**。
   `XposedHelpers.findAndHookMethod` 返回 `XC_MethodHook.Unhook`，写成 `void` 会在
   运行时抛 `NoSuchMethodError`，报错里的类名是 LSPosed 混淆后的实现类，
   很容易误判成"App 内置了 Xposed 副本"。
2. **meta-data 不能省**。只放 `assets/xposed_init` 时 LSPosed 模块列表里看不到，
   补上 `xposedmodule` / `xposeddescription` / `xposedminversion` 才被识别。

## 兼容性

针对 `com.netease.cloudmusic.watch` 3.0.39（arm64）验证通过，3.0.32 同样适用
（`decodeStreamDirectly` 在两个版本里名字相同）。换版本后如果封面又空，
先看 `logcat` 里还有没有 `libstatic-webp.so` 报错，再确认方法名有没有变。
