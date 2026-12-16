#!/usr/bin/env python3
"""通过 pty 驱动 spd_dump，等设备进 BROM 后执行命令（写分区/读分区）。

用法: python3 spd_linux.py --wait 600 --cmd "w boot /path/boot.img;reset"
"""
import argparse
import os
import pty
import select
import signal
import sys
import time

BASE = os.path.dirname(os.path.abspath(__file__))
BIN = os.path.join(BASE, "spd_dump")
FDL_DIR = os.path.join(BASE, "fdl")
LOG = "/tmp/spd_linux.log"


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--wait", type=int, default=600)
    ap.add_argument("--cmd", required=True, help="FDL2 后执行的命令，分号分隔")
    ap.add_argument("--work", default="/tmp", help="工作目录（savepath 相对路径）")
    args = ap.parse_args()

    queue = [c.strip() for c in args.cmd.split(";") if c.strip()]
    argv = [
        BIN, "--wait", str(args.wait), "--verbose", "1",
        "fdl", f"{FDL_DIR}/fdl1-sign.bin", "0x5500",
        "fdl", f"{FDL_DIR}/fdl2-sign.bin", "0x9efffe00",
        "exec", "keep_charge", "0", "blk_size", "0xf000",
    ]

    logf = open(LOG, "ab", buffering=0)
    logf.write(f"\n===== {time.strftime('%H:%M:%S')} {args.cmd} =====\n".encode())
    pid, fd = pty.fork()
    if pid == 0:
        os.chdir(args.work)
        os.execv(argv[0], argv)

    buf = b""
    deadline = time.time() + args.wait + 120
    while time.time() < deadline:
        r, _, _ = select.select([fd], [], [], 1.0)
        if not r:
            continue
        try:
            chunk = os.read(fd, 4096)
        except OSError:
            break
        if not chunk:
            break
        logf.write(chunk)
        buf += chunk
        text = buf.decode("utf-8", "replace")
        if "FDL2" in text:
            buf = b""
            if queue:
                cmd = queue.pop(0)
                print("[send]", cmd, flush=True)
                os.write(fd, (cmd + "\r\n").encode())
            else:
                print("[ready] FDL2", flush=True)
    try:
        os.kill(pid, signal.SIGTERM)
    except ProcessLookupError:
        pass
    logf.close()
    print("[exit] 日志:", LOG)
    return 0


if __name__ == "__main__":
    sys.exit(main())
