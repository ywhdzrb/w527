# W527 手表远程控制

在任意网络下（家庭 WiFi / 移动数据）远程查看并操作手表屏幕。

## 架构

```text
手表 App（WatchRemote，前台服务）
    │  TCP 9443（JSON 行协议，主动连出，token 鉴权）
    ▼
电脑 server.py（asyncio + websockets）
    ├─ TCP 9443   手表连接
    ├─ WS 8444    浏览器控制台
    └─ HTTP 8081  控制台页面（index.html）
    ▲
浏览器（电脑/手机）打开 http://<电脑地址>:8081/?token=<TOKEN>
```

手表主动连出，因此不需要手表有公网 IP，也不受路由器入站限制。App 会依次尝试默认网络和其余已连接网络（WiFi 失败自动绑定 LTE 走公网）。

## 电脑端

```bash
cd tools/remote-control
# token.txt 为本地凭据，不随仓库分发；首次使用先生成
[ -f token.txt ] || openssl rand -hex 16 > token.txt
cat token.txt                      # TOKEN（发窗口和手表 App 都用它）

systemctl --user status watch-remote.service watch-remote-web.service
systemctl --user enable --now watch-remote.service watch-remote-web.service
```

端口：TCP 9443（手表）、WS 8444（浏览器）、HTTP 8081（页面）。
外网访问：`http://[电脑公网IPv6]:8081/?token=<TOKEN>`（移动宽带下 80/443/8080 被封，8081 可用）。

本机访问若 Firefox 被代理干扰，用 `http://localhost:8081/?token=<TOKEN>`。

## 手表端

WatchRemote App（`watch-app/` 下执行 `bash build.sh` 生成 APK）：

1. 安装后打开，填服务器地址（局域网 IPv4 或公网 IPv6；手表开着 CMFA/FlClash VPN
   时 IPv6 会被阻断，请填局域网 IPv4 `192.168.x.x`）、端口（9443）、token，点「保存并启动」
2. 允许电池优化白名单（界面按钮）
3. 开机自启（BootReceiver），前台服务常驻

首次启动后需要在 KSU 管理器（ReSukiSU）的超级用户列表里给 WatchRemote 授权 root——App 的 screencap/input 命令依赖 su。授权后重启 App 进程（否则 mount namespace 里 su 仍不可见）。

## 控制台功能

- 实时画面（约 1.7 fps，JPEG）
- 点按 / 滑动（鼠标操作 canvas）
- 返回 / 主页 / 电源 / 音量
- ASCII 文本输入（`input text`）
- root shell 命令执行

## 已知限制

- 同 WiFi 但路由器开启 AP 隔离时，App 自动改走 LTE（公网），消耗少量流量
- 文本输入只支持 ASCII（`input text` 的限制）
- 帧率受 `screencap` + JPEG 压缩限制
- 公网暴露端口务必保管好 token；token 泄露等于手表 root 权限泄露

## 文件

| 文件 | 说明 |
| --- | --- |
| server.py | 服务端（TCP + WebSocket 转发） |
| index.html | 浏览器控制台 |
| token.txt | 鉴权 token（本地生成，不随仓库分发） |
| watch-app/ | 手表 App 源码与构建脚本（build.sh） |
