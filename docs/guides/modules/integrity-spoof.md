# IntegritySpoof：Java 层设备完整性伪装

Xposed 模块（包名 `com.example.integrityspoof`，入口 `com.example.integrityspoof.IntegritySpoof`），对每个加载的应用进程做 Java 层伪装，绕过常见 root/模拟器/未认证检测。

## 做的 hook

- `Build` 字段改成 Pixel 3a（`google/sargo`，`TAGS=release-keys`、`TYPE=user`、`FINGERPRINT/MODEL/BRAND/MANUFACTURER/DEVICE/PRODUCT`）
- `File.exists`：`ROOT_PATHS` 里的 `/su`、`/system/xbin/su`、`/sbin/magisk`、`/data/adb/modules`、`/data/adb/ksu` 等路径返回 `false`
- `Runtime.exec`：拦截带 su/magisk 的命令
- `PackageManager.getPackageInfo`：隐藏 Magisk / LSPosed Manager / Shizuku / WebPFix / 本模块等包名
- `Play Integrity`：`IntegrityTokenResponse.token()` 返回本地伪造的 JWT verdict（仅对本地解析 verdict 的应用有效）
- Play Store（`com.android.vending`）：关闭 `UncertifiedDeviceActivity` 全屏警告，并把 `GmsDeviceComplianceResponse` 的两个 boolean 置 `true`
- `com.dw.launcher`：`Activity.onResume` 清 `FLAG_FULLSCREEN`（W527 桌面全屏修正）

源码里还有未接入 `handleLoadPackage` 的 `hookStatusBarGlass`（把控制中心按钮的渐变高光 `GradientDrawable` 替换成纯色 `0xFF1A1A1A`），当前不生效。

## 限制

只 hook Java 层，native 检测（读 `/proc`、syscall、SELinux、独立反作弊）无效；把 token 发到服务器验签的 Play Integrity 也会被拒。日常 root 侧更推荐用 KernelSU 自带隐藏与 PlayIntegrityFork 模块。

## 构建与启用

```bash
./build.sh    # 依赖 Android SDK（ANDROID_SDK_ROOT，含 platforms/android-34 与 build-tools）、JDK 11+；产物 integrityspoof.apk
```

Vector 2.2 中启用并给目标应用加 scope。
