#!/usr/bin/env python3
"""手表远程控制服务端。

架构：
  手表 App 主动连接本机公网 IPv6 的 TCP 端口（9443），发送 JSON 行消息；
  浏览器打开 Web 控制台（8444），WebSocket 通信。
  服务端在两侧之间转发消息。

协议：每行一个 JSON。
  手表 -> 服务端：
    {"type":"hello","token":"..."}           握手
    {"type":"frame","w":408,"h":502,"data":"<base64 jpeg>"}  屏幕帧
    {"type":"status","msg":"..."}            状态文本
  服务端 -> 手表：
    {"cmd":"start_stream"} {"cmd":"stop_stream"}
    {"cmd":"tap","x":1,"y":2} {"cmd":"swipe","x1":..,"y1":..,"x2":..,"y2":..,"ms":300}
    {"cmd":"text","s":"..."} {"cmd":"key","code":4}
    {"cmd":"shell","cmd":"..."} {"cmd":"wake"}
"""
import asyncio
import json
import os
import sys

import websockets

TOKEN = os.environ.get("RC_TOKEN", "change-me-please")
TCP_PORT = int(os.environ.get("RC_PORT", "9443"))
WS_PORT = int(os.environ.get("RC_WS_PORT", "8444"))

watch_writer = None
browsers = set()


async def broadcast(line: bytes):
    """把一行 JSON 转发给所有浏览器。"""
    for ws in list(browsers):
        try:
            await ws.send(line.decode("utf-8", "replace").strip())
        except Exception:
            browsers.discard(ws)


async def handle_watch(reader, writer):
    global watch_writer
    peer = writer.get_extra_info("peername")
    print(f"[watch] connected {peer}", flush=True)
    # TCP keepalive：检测半死连接（App 进程被杀/网络切换时 TCP 仍开着）
    try:
        import socket as _socket
        sock = writer.get_extra_info("socket")
        if sock is not None:
            sock.setsockopt(_socket.SOL_SOCKET, _socket.SO_KEEPALIVE, 1)
            sock.setsockopt(_socket.IPPROTO_TCP, _socket.TCP_KEEPIDLE, 60)
            sock.setsockopt(_socket.IPPROTO_TCP, _socket.TCP_KEEPINTVL, 10)
            sock.setsockopt(_socket.IPPROTO_TCP, _socket.TCP_KEEPCNT, 3)
    except Exception:
        pass
    try:
        line = await asyncio.wait_for(reader.readline(), timeout=10)
        msg = json.loads(line.decode())
        if msg.get("type") != "hello" or msg.get("token") != TOKEN:
            print("[watch] bad token, reject", flush=True)
            writer.close()
            return
        watch_writer = writer
        await broadcast(json.dumps({"type": "log", "msg": f"watch online {peer}"}).encode())
        while True:
            line = await asyncio.wait_for(reader.readline(), timeout=180)
            if not line:
                break
            await broadcast(line)
    except asyncio.TimeoutError:
        print("[watch] read timeout", flush=True)
    except Exception as exc:
        print(f"[watch] error: {exc}", flush=True)
    finally:
        if watch_writer is writer:
            watch_writer = None
        writer.close()
        await broadcast(json.dumps({"type": "log", "msg": "watch offline"}).encode())
        print(f"[watch] disconnected {peer}", flush=True)


async def handle_browser(ws):
    global watch_writer
    browsers.add(ws)
    print(f"[web] browser connected ({len(browsers)})", flush=True)
    try:
        async for raw in ws:
            try:
                data = json.loads(raw)
            except Exception:
                continue
            if data.get("auth") != TOKEN:
                await ws.send(json.dumps({"type": "log", "msg": "bad token"}))
                continue
            if watch_writer is None:
                await ws.send(json.dumps({"type": "log", "msg": "watch offline"}))
                continue
            if watch_writer.is_closing():
                continue
            try:
                watch_writer.write((json.dumps(data) + "\n").encode())
                await watch_writer.drain()
            except Exception as exc:
                print(f"[watch] write failed: {exc}", flush=True)
                watch_writer = None
                await ws.send(json.dumps({"type": "log", "msg": "watch offline"}))
    finally:
        browsers.discard(ws)
        print(f"[web] browser left ({len(browsers)})", flush=True)


async def main():
    # IPv6 监听（公网 IPv6 直连场景）
    tcp_server = await asyncio.start_server(handle_watch, "::", TCP_PORT)
    print(f"[server] TCP (watch) listening [::]:{TCP_PORT}", flush=True)
    # IPv4 监听（手表 VPN 阻断 IPv6 时走局域网 IPv4）
    tcp4 = None
    try:
        tcp4 = await asyncio.start_server(handle_watch, "0.0.0.0", TCP_PORT)
        print(f"[server] TCP (watch) listening 0.0.0.0:{TCP_PORT}", flush=True)
    except OSError as exc:
        print(f"[server] IPv4 bind failed: {exc}", flush=True)
    print(f"[server] WebSocket (browser) listening [::]:{WS_PORT}", flush=True)
    async with websockets.serve(handle_browser, "::", WS_PORT):
        tasks = [tcp_server.serve_forever()]
        if tcp4 is not None:
            tasks.append(tcp4.serve_forever())
        await asyncio.gather(*tasks)


if __name__ == "__main__":
    asyncio.run(main())
