# 手表智能体（ask）

手表上的极简 AI 智能体。Termux + 一个 sh 脚本，无 App、无 WebView。
（另有带 WebView 界面的原生 App 版 `watch-agent` 在 `watch-agent`，不在本仓库。）

> 状态（2026-12-25）：脚本使用当前 ReSukiSU（KernelSU）授权 Termux root；5.10 移植已
> 真机启动过但验证暂停（设备运行 4.14 #104），暂未在 5.10 环境验证。

## 使用

打开 Termux（桌面图标 Termux），输入：

```sh
ask "现在几点"
ask "剩下多少电"
ask "打开 WiFi 并告诉我状态"
ask "截一张图看看屏幕"
```

AI 需要操作设备时会自己执行 shell 命令，把真实输出拿回来再回答。

## 首次使用

第一次运行 `ask` 且需要执行命令时，手表屏幕会弹 KSU 授权窗，点「允许」。
如果没弹，去 ReSukiSU 管理器 → 超级用户 → 给 Termux 授权。

## 配置

- API key：手表 Termux 里的 `~/.ask_key`（即 `/data/data/com.termux/files/home/.ask_key`，DeepSeek 官方）
- 换模型：`ASK_MODEL=deepseek-reasoner ask "..."` 或改脚本
- 换端点：`ASK_API=https://api.deepseek.com/v1`（也支持任何 OpenAI 兼容服务）
- 工具循环上限：`ASK_TURNS=6`

## 原理

- ask 脚本用 curl 调 DeepSeek chat/completions（非流式，避开了 SSE 兼容问题）
- 系统提示告诉模型：可以输出 ```sh 代码块，由设备执行后回传
- 执行时清掉 Termux 的 LD_LIBRARY_PATH，系统二进制（input/am/wm/dumpsys）才能正常跑
- 黑名单拦截 reboot/format/rm -rf 等破坏性命令

## 文件

- 仓库内脚本：`ask`（本目录）
- `/data/data/com.termux/files/usr/bin/ask` 主脚本
- `/data/data/com.termux/files/home/.ask_key` API key
- `/data/data/com.termux/files/home/.bashrc` 启动提示 + 授权触发
