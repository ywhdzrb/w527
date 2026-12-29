# IMEFix：W527 输入法与 F9 熄屏模块

Xposed 模块（包名 `com.example.imefix`，入口 `com.example.imefix.IMEFix`），通过 Vector 2.2（LSPosed fork）加载，解决 408x502 小屏输入体验与 F9 熄屏。

## 功能

- **讯飞输入法网络伪装**：hook `ConnectivityManager` 的 `getActiveNetworkInfo` / `getNetworkInfo` / `getActiveNetwork`，伪装成有网络连接。内核 WiFi 未适配时通过 `adb reverse` 代理联网，系统没有默认网络，讯飞语音会判「无网络」拒绝启动。
- **系统原生全屏提取编辑（Extract Mode）**：所有输入框 `onStartInput` 清掉 `NO_FULLSCREEN` / `NO_EXTRACT_UI`，并 hook `onEvaluateFullscreenMode`（FlyIME、`InputMethodService`、讯飞 16.x 的 `ImeInner`、`KeyboardManagerService`）强制全屏。轮询 `android.R.id.inputExtractEditText` 与输入连接做双向同步：用 `getTextBeforeCursor(10000,0)` / `getTextAfterCursor(10000,0)` 加反射 `InputMethodService.mComposing` 拼出全文灌入提取区（修 WebView 空白），提取区删改通过 `beginBatchEdit` + `deleteSurroundingText` + `commitText` 写回；`sComposingText` 字段只赋值未读取。
- **长按编辑面板**：hook `TextView.onTouchEvent`，仅对 `EditText` 生效——长按弹出全屏 `Dialog` 内独立 `EditText` 编辑全文，点完成 `target.setText` 回填并 `requestFocus()`。
- **F9 短按熄屏**：hook `PhoneWindowManager.interceptKeyBeforeQueueing`。W527 的 F9 在 Android 层是 `KEYCODE_F9 = 139`（兼容 132），420 ms 内无第二击且已松手才熄屏；`sF9Down` 标志区分按住，双击/三击/长按放行系统行为。日志关键字 `IMEFix: F9 short press -> sleep`。

## 作用域

Vector 2.2 中至少给 `system`、`system_server`（F9 hook 在 `system_server`）、`com.iflytek.inputmethod` 和需要全屏编辑的应用加 scope。只写 `android` 不会触发 `system_server` 加载。

## 构建

```bash
./build.sh    # 依赖 Android SDK（ANDROID_SDK_ROOT，含 platforms/android-34 与 build-tools）、JDK 11+；产物 imefix.apk
```

`stub/` 是 Xposed API 的编译期桩（不进 dex，运行时由框架提供），方法签名必须与真实 API 一致。debug key 签名。

## 相关

- `modules/xposed-f9sleep`：已废弃的独立 F9 模块（keycode 写错为 132）
- `modules/f9`：不依赖 Xposed 的纯 shell F9 手势引擎（v12，KernelSU `service.d` 自启）
- 注意事项：Vector 需删掉自身 `zygisk/armeabi-v7a.so`（Android 9 注入失败）；模块更新后重启设备。
