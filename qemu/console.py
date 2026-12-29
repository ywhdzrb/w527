#!/usr/bin/env python3
"""通过 pty 操作 QEMU 串口 console shell 并自动执行命令。

用法:
    ./console.py "uname -a" "getprop ro.build.version.release"
    ./console.py --timeout 60 "id"

启动 QEMU（与 start.sh 相同设备，无图形），等待出现 "console:/ $" 提示符后
依次发送命令，收集输出到 logs/console-<时间>.log 并打印。用于无人值守验证。
"""
import argparse
import os
import pty
import select
import signal
import subprocess
import sys
import time

QDIR = os.path.dirname(os.path.abspath(__file__))
GSI = os.environ.get("GSI_IMG", os.path.expanduser(os.environ.get("W527_BACKUP", "~/W527-root")) + "/gsi/aosp12/system-squeak-arm64-ab-vanilla.img")
OVERLAY = os.environ.get("QEMU_OVERLAY", os.environ.get("TMPDIR", "/tmp").rstrip("/") + "/qemu-system-overlay.qcow2")
APPEND = ("console=ttyAMA0 earlycon=pl011,0x09000000 loglevel=4 ignore_loglevel log_buf_len=8M audit=0 root=/dev/vda ro "
          "init=/init androidboot.selinux=permissive androidboot.hardware=qemu")


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--timeout", type=int, default=40, help="等待 shell 的总超时秒数")
    ap.add_argument("--settle", type=float, default=0.6, help="每条命令后等待秒数")
    ap.add_argument("--min-wait", type=float, default=0.0, help="启动后至少等待多少秒才发送命令（等后台 console 拉起）")
    ap.add_argument("--hold", type=float, default=0.0, help="全部命令发完后继续收集输出多少秒再退出")
    ap.add_argument("cmds", nargs="+", help="要执行的命令")
    args = ap.parse_args()

    for path, hint in [
        (GSI, "先运行一次 ./start.sh 创建 overlay，或设置 GSI_IMG / W527_BACKUP"),
        (OVERLAY, "先运行一次 ./start.sh 创建 overlay，或设置 QEMU_OVERLAY"),
        (os.path.join(QDIR, "vendor.img"), "先运行一次 ./start.sh 生成 vendor.img"),
        (os.path.join(QDIR, "userdata.img"), "先运行一次 ./start.sh 生成 userdata.img"),
    ]:
        if not os.path.isfile(path):
            print(f"缺少 {path}（{hint}）", file=sys.stderr)
            return 1

    cmd = [
        "qemu-system-aarch64", "-M", "virt,gic-version=3", "-cpu", "cortex-a72",
        "-smp", "4", "-m", "4096", "-no-reboot",
        "-kernel", os.path.join(QDIR, "Image-5.10-qemu"),
        "-dtb", os.path.join(QDIR, "virt-qemu.dtb"),
        "-append", APPEND,
        "-drive", f"if=none,id=sys,file={OVERLAY},format=qcow2,readonly=on",
        "-device", "virtio-blk-pci,drive=sys",
        "-drive", f"if=none,id=data,file={os.path.join(QDIR, 'userdata.img')},format=raw",
        "-device", "virtio-blk-pci,drive=data",
        "-drive", f"if=none,id=vnd,file={os.path.join(QDIR, 'vendor.img')},format=raw,readonly=on",
        "-device", "virtio-blk-pci,drive=vnd",
        "-netdev", "user,id=net0,hostfwd=tcp:127.0.0.1:5555-:5555",
        "-device", "virtio-net-pci,netdev=net0",
        "-device", "virtio-rng-pci",
        "-device", "virtio-gpu-pci",
        "-device", "virtio-tablet-pci",
        "-device", "virtio-keyboard-pci",
        "-display", "none", "-serial", "stdio", "-monitor", "none",
    ]

    master, slave = pty.openpty()
    proc = subprocess.Popen(cmd, stdin=slave, stdout=slave, stderr=slave, close_fds=True)
    os.close(slave)

    buf = bytearray()
    t0 = time.time()
    ready = False
    i = 0
    last_send = 0.0
    try:
        while time.time() - t0 < args.timeout:
            r, _, _ = select.select([master], [], [], 0.2)
            if r:
                try:
                    data = os.read(master, 65536)
                except OSError:
                    break
                buf += data
                sys.stdout.buffer.write(data)
                sys.stdout.buffer.flush()
            now = time.time()
            if not ready and b"console:/ $" in buf and now - t0 > args.min_wait:
                ready = True
                os.write(master, b"\n")
                last_send = now
            if ready and i < len(args.cmds) and now - last_send > args.settle:
                os.write(master, (args.cmds[i] + "\n").encode())
                i += 1
                last_send = now
            if ready and i >= len(args.cmds) and now - last_send > args.settle + args.hold:
                break
    finally:
        proc.send_signal(signal.SIGTERM)
        try:
            proc.wait(timeout=3)
        except Exception:
            proc.kill()

    logdir = os.path.join(QDIR, "logs")
    os.makedirs(logdir, exist_ok=True)
    logpath = os.path.join(logdir, time.strftime("console-%Y%m%d-%H%M%S.log"))
    with open(logpath, "wb") as f:
        f.write(buf)
    print(f"\n[saved] {logpath}")
    return 0 if ready else 1


if __name__ == "__main__":
    sys.exit(main())
