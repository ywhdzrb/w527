#!/usr/bin/env python3
"""WatchRemote 远程命令工具：rc.py '<shell 命令>'"""
import asyncio
import json
import os
import sys
from pathlib import Path

import websockets

TOKEN_FILE = Path(os.environ.get(
    "RC_TOKEN_FILE", Path(__file__).resolve().parent / "token.txt"))
TOKEN = TOKEN_FILE.read_text().strip()
URL = os.environ.get("RC_URL", "ws://[::1]:8444")


async def main():
    cmd = " ".join(sys.argv[1:])
    async with websockets.connect(URL, open_timeout=5) as ws:
        await ws.send(json.dumps({"auth": TOKEN, "cmd": "shell", "command": cmd}))
        try:
            while True:
                msg = await asyncio.wait_for(ws.recv(), timeout=30)
                m = json.loads(msg)
                if m.get("type") == "log" and "offline" in m.get("msg", ""):
                    print("[watch offline]")
                    return
                print(m.get("msg", ""))
        except asyncio.TimeoutError:
            pass


asyncio.run(main())
