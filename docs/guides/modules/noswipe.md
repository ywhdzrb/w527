# NoSwipe：禁用手表底部上滑手势

Xposed 模块（包名 `com.example.noswipe`，入口 `com.example.noswipe.NoSwipe`），作用域 `com.android.systemui`。

W527 的 SystemUI 手势链：`QuickStepController` → `NavigationBarView.isQuickStepSwipeUpEnabled()` → `OverviewProxyService.shouldShowSwipeUpUI()`，以及 `EdgeGestureController` 的边缘上滑回桌面。模块把三处都拦掉，避免全屏应用/游戏被误触上滑退出：

- hook `OverviewProxyService.shouldShowSwipeUpUI` 返回 `false`
- hook `NavigationBarView.isQuickStepSwipeUpEnabled` 返回 `false`
- hook `EdgeGestureController.isGestureGloballyBlocked` 返回 `true`

## 构建与启用

```bash
./build.sh    # 依赖 Android SDK（ANDROID_SDK_ROOT，含 platforms/android-34 与 build-tools）、JDK 11+；产物 noswipe.apk
```

安装后在 Vector 2.2 中启用并勾选 scope：`com.android.systemui`。
