# F9 熄屏模块（已废弃，已并入 IMEFix）

> 2026-12-17：本目录的独立 `F9Sleep.apk` 是早期版本，`F9Sleep.java` 只匹配
> `KEYCODE_F9 = 132`；W527 的 F9 在 Android 层实际是 **139（KEYCODE_MENU）**，
> 所以它不会响应真机 F9，也不含 IMEFix 的 `sF9Down` 长按保护（防止按住 F9 误熄屏）。
>
> 当前有效的 F9 短按熄屏逻辑在 `modules/xposed-imefix/src/com/example/imefix/IMEFix.java`
> （`KEYCODE_F9 = 139`，兼容 132；420 ms 双击窗口；长按放行系统行为），由 Vector 2.2
> 加载。真机请停用本模块，只启用 IMEFix。详见 `docs/reference/root-4.14.md` 与
> `docs/reference/4.14-display.md`。
>
> 另有一套不依赖 Xposed 的纯 shell 实现：`modules/f9`（evdev + 常驻 PowerCtl
> `app_process` + KernelSU `service.d` 自启，v12 单/双/长按），见 `docs/guides/modules/f9-engine.md`。
