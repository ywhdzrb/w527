#!/usr/bin/env python3
"""W527 自动 debug 平台主机侧工具。

一条命令完成：等待 adb、系统/USB/VINTF 状态检查、fb0 截图与花屏/黑屏分析、
日志收集、重启测试（含失败后等冷启动并自动读取上次 warm boot 留在
/data/w527 的日志）、vendor 配置部署。

依赖：adb（PATH 中）、python3 + Pillow（仅截图写 PNG 用）。
"""

import argparse
import hashlib
import os
import shutil
import subprocess
import sys
import time
from datetime import datetime

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
VENDOR_CONFIG = os.path.join(ROOT, "realdevice", "vendor-config")
DEFAULT_REPORT_DIR = os.path.join(ROOT, "tools", "autodebug", "reports")

USB_PROPS = [
    "sys.usb.config",
    "sys.usb.state",
    "sys.usb.configfs",
    "sys.usb.ffs.ready",
    "sys.usb.controller",
    "persist.sys.usb.config",
    "init.svc.adbd",
]


def run(cmd, timeout=20, binary=False, check=False):
    try:
        res = subprocess.run(
            cmd, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
            timeout=timeout, check=check,
        )
    except subprocess.TimeoutExpired:
        return 124, b"" if binary else "", "timeout"
    except FileNotFoundError as exc:
        return 127, b"" if binary else "", str(exc)
    out = res.stdout if binary else res.stdout.decode("utf-8", "replace")
    err = res.stderr.decode("utf-8", "replace")
    return res.returncode, out, err


def adb(args, timeout=20, binary=False):
    return run(["adb"] + list(args), timeout=timeout, binary=binary)


def sh(cmd, timeout=20, binary=False):
    return adb(["shell", cmd], timeout=timeout, binary=binary)


def sh_out(cmd, timeout=20):
    rc, out, _ = sh(cmd, timeout=timeout)
    return out.replace("\r", "").strip() if rc == 0 else ""


def device_online():
    rc, out, _ = adb(["devices"], timeout=5)
    if rc != 0:
        return False
    for line in out.splitlines()[1:]:
        parts = line.split()
        if len(parts) >= 2 and parts[1] == "device":
            return True
    return False


def wait_device(timeout=90, interval=1.0, label="adb"):
    start = time.time()
    last_note = 0.0
    while time.time() - start < timeout:
        if device_online():
            elapsed = time.time() - start
            print(f"[OK] {label} 上线，耗时 {elapsed:.1f}s")
            return True
        now = time.time()
        if now - last_note >= 10:
            print(f"[..] 等待 {label} 上线 ({now - start:.0f}s/{timeout}s)")
            last_note = now
        time.sleep(interval)
    print(f"[FAIL] {label} 在 {timeout}s 内未上线")
    return False


def ensure_root():
    rc, out, _ = sh("id")
    if rc != 0:
        return False
    if "uid=0" in out:
        return True
    print("[..] adb root")
    adb(["root"], timeout=10)
    time.sleep(1)
    wait_device(20, label="adb(root)")
    return "uid=0" in sh_out("id")


def get_props(props):
    quoted = " ".join(props)
    out = sh_out(f"for p in {quoted}; do echo \"$p=$(getprop $p)\"; done")
    result = {}
    for line in out.splitlines():
        if "=" in line:
            k, v = line.split("=", 1)
            result[k] = v
    return result


def collect_info():
    data = {"collected_at": datetime.now().isoformat(timespec="seconds")}
    data["uptime"] = sh_out("cut -d' ' -f1 /proc/uptime")
    data["version"] = sh_out("cat /proc/version")
    data["props"] = get_props([
        "sys.boot_completed", "dev.bootcomplete",
        "ro.crypto.state", "ro.crypto.type",
        "ro.hardware.egl", "ro.hardware.hwcomposer", "ro.vndk.version",
        "sys.usb.config", "sys.usb.state", "sys.usb.configfs",
        "sys.usb.ffs.ready", "sys.usb.controller", "persist.sys.usb.config",
        "init.svc.adbd",
    ])
    data["procs"] = sh_out(
        "for p in system_server surfaceflinger com.android.systemui "
        "com.android.launcher3 zygote64 zygote; do printf '%s=%s ' $p $(pidof $p); done"
    )
    data["oops_count"] = sh_out("dmesg | grep -ciE 'Oops|Kernel panic'")
    data["udc"] = sh_out(
        "for u in /sys/class/udc/*; do [ -e \"$u\" ] && echo \"$u=$(cat $u/state 2>/dev/null)\"; done"
    )
    data["fb"] = sh_out(
        "for f in name virtual_size stride bits_per_pixel; do "
        "printf '%s=%s ' $f \"$(cat /sys/class/graphics/fb0/$f 2>/dev/null)\"; done"
    )
    data["vtcon1"] = sh_out("cat /sys/class/vtconsole/vtcon1/bind 2>/dev/null")
    return data


def print_info(info):
    print("== 系统 ==")
    print(f"时间:     {info['collected_at']}")
    print(f"uptime:   {info['uptime']}s")
    print(f"内核:     {info['version']}")
    p = info["props"]
    print(f"boot:     sys.boot_completed={p.get('sys.boot_completed')} dev={p.get('dev.bootcomplete')}")
    print(f"crypto:   {p.get('ro.crypto.state')}/{p.get('ro.crypto.type')}  vndk={p.get('ro.vndk.version')}")
    print(f"graphics: egl={p.get('ro.hardware.egl')} hwc={p.get('ro.hardware.hwcomposer')}")
    print(f"进程:     {info['procs']}")
    print(f"Oops:     {info['oops_count']}  vtcon1={info['vtcon1']}  fb={info['fb']}")
    print("== USB ==")
    for key in USB_PROPS:
        if key in p:
            print(f"  {key}={p[key]}")
    if info["udc"]:
        print(f"  udc: {info['udc']}")


def capture_fb0(out_dir=None):
    """读取 /dev/graphics/fb0，保存 raw 与 PNG，并返回分析结果。"""
    size = sh_out("cat /sys/class/graphics/fb0/virtual_size")
    stride = sh_out("cat /sys/class/graphics/fb0/stride")
    bpp = sh_out("cat /sys/class/graphics/fb0/bits_per_pixel")
    try:
        w, h = [int(x) for x in size.split(",")]
        stride = int(stride)
        bpp = int(bpp)
    except Exception:
        return None
    if bpp != 32:
        return {"error": f"unsupported bpp={bpp}"}
    rc, raw, err = sh("cat /dev/graphics/fb0", timeout=15, binary=True)
    if rc != 0 or len(raw) < stride * h:
        return {"error": f"fb0 read failed rc={rc} len={len(raw)} {err}"}
    raw = raw[: stride * h]
    if out_dir:
        os.makedirs(out_dir, exist_ok=True)
        raw_path = os.path.join(out_dir, "fb0.raw")
        png_path = os.path.join(out_dir, "fb0.png")
        with open(raw_path, "wb") as fh:
            fh.write(raw)
    else:
        png_path = None
    # 分析：非零比例、相邻行差异（花屏时行差极大）
    pixels = memoryview(raw)
    nonzero = 0
    for i in range(0, len(raw), 4):
        if raw[i] or raw[i + 1] or raw[i + 2]:
            nonzero += 1
    row_means = []
    prev = None
    for y in range(h):
        row = raw[y * stride: y * stride + w * 4]
        if prev is not None:
            diff = 0
            for x in range(0, w * 4, 4):
                diff += abs(row[x] - prev[x]) + abs(row[x + 1] - prev[x + 1]) + abs(row[x + 2] - prev[x + 2])
            row_means.append(diff / (w * 3))
        prev = row
    mean_rowdiff = sum(row_means) / len(row_means) if row_means else 0.0
    result = {
        "width": w, "height": h, "stride": stride,
        "nonzero_ratio": round(nonzero / (w * h), 3),
        "mean_rowdiff": round(mean_rowdiff, 2),
        "png": png_path,
    }
    if result["nonzero_ratio"] < 0.01:
        result["verdict"] = "黑屏"
    elif mean_rowdiff > 12:
        result["verdict"] = "疑似花屏"
    else:
        result["verdict"] = "正常"
    if png_path:
        try:
            import numpy as np
            from PIL import Image
            # fb0 是 XRGB8888（小端字节序 B,G,R,X），转 RGB 输出 PNG
            arr = np.frombuffer(raw, dtype=np.uint8).reshape(h, stride)[:, : w * 4].reshape(h, w, 4)
            Image.fromarray(arr[:, :, [2, 1, 0]], "RGB").save(png_path)
        except ImportError:
            result["png_error"] = "需要 Pillow/numpy"
    return result


def read_data_w527():
    """列出 /data/w527 日志与最近一次 usbfix 日志内容。"""
    out = sh_out("ls -lt /data/w527/ 2>/dev/null | head -15")
    print("== /data/w527 日志 ==")
    print(out if out else "  (无)")
    latest = sh_out("ls -t /data/w527/usbfix-*.log 2>/dev/null | head -1")
    if latest:
        print(f"== 最近一次 usbfix: {latest} ==")
        print(sh_out(f"cat {latest}", timeout=15))


def collect_logs(out_dir):
    os.makedirs(out_dir, exist_ok=True)
    items = {
        "dmesg.txt": "dmesg",
        "logcat_all.txt": "logcat -d -b all",
        "logcat_crash.txt": "logcat -d -b crash",
        "vintf.txt": "vintf",
        "data_w527.txt": "ls -lt /data/w527; for f in $(ls -t /data/w527/*.log 2>/dev/null | head -4); do echo ==== $f; cat $f; done",
        "props.txt": "getprop",
        "proc.txt": "ps -A -o USER,PID,NAME",
    }
    for name, cmd in items.items():
        rc, out, err = sh(cmd, timeout=25)
        with open(os.path.join(out_dir, name), "w", encoding="utf-8") as fh:
            fh.write(out)
            if rc != 0:
                fh.write(f"\n[rc={rc}] {err}\n")
    shot = capture_fb0(out_dir)
    print(f"[OK] 日志已收集到 {out_dir}")
    if shot:
        print(f"[OK] 截图 {shot.get('png')} 判定={shot.get('verdict')} "
              f"nonzero={shot.get('nonzero_ratio')} rowdiff={shot.get('mean_rowdiff')}")
    return shot


def cmd_wait(args):
    ok = wait_device(args.timeout, label="adb")
    if ok:
        print(sh_out("echo up=$(cut -d' ' -f1 /proc/uptime) boot=$(getprop sys.boot_completed)"))
    return 0 if ok else 1


def cmd_info(args):
    if not device_online():
        print("[FAIL] 设备离线")
        return 1
    print_info(collect_info())
    return 0


def cmd_shot(args):
    if not device_online():
        print("[FAIL] 设备离线")
        return 1
    if not sh_out("id | grep -o 'uid=0'") and not args.no_root:
        ensure_root()
    res = capture_fb0(args.out)
    if res is None or "error" in (res or {}):
        print(f"[FAIL] 截图失败: {res}")
        return 1
    print(res)
    return 0


def cmd_usb(args):
    if not device_online():
        print("[FAIL] 设备离线")
        return 1
    ensure_root()
    print_info(collect_info())
    read_data_w527()
    return 0


def cmd_logs(args):
    if not device_online():
        print("[FAIL] 设备离线")
        return 1
    ensure_root()
    out = args.out or os.path.join(DEFAULT_REPORT_DIR, datetime.now().strftime("%Y%m%d-%H%M%S"))
    collect_logs(out)
    return 0


def cmd_reboot_test(args):
    if not device_online():
        print("[FAIL] 设备离线")
        return 1
    ensure_root()
    before = collect_info()
    print_info(before)
    print("\n== 执行 adb reboot ==")
    adb(["reboot"], timeout=10)
    t0 = time.time()
    ok = wait_device(args.timeout, label="重启后 adb")
    report = {
        "reboot_at": datetime.now().isoformat(timespec="seconds"),
        "online": ok,
        "elapsed_s": round(time.time() - t0, 1),
    }
    if not ok:
        print("[FAIL] warm reboot 后 adb 未上线")
        if args.wait_cold > 0:
            print(f"[..] 请手动长按电源 10 秒断电、等 2 秒按电源开机；"
                  f"等待冷启动上线（最多 {args.wait_cold}s）并自动抓取上次 warm boot 日志")
            if wait_device(args.wait_cold, label="冷启动 adb"):
                ensure_root()
                print("\n== 上一次 warm boot 留在 /data/w527 的日志 ==")
                read_data_w527()
                out = args.out or os.path.join(
                    DEFAULT_REPORT_DIR, "reboot-fail-" + datetime.now().strftime("%Y%m%d-%H%M%S"))
                collect_logs(out)
                print(f"[REPORT] 失败报告: {out}")
        return 1

    # 等待 boot_completed 与 usbfix 完成
    deadline = time.time() + args.boot_timeout
    while time.time() < deadline:
        if sh_out("getprop sys.boot_completed") == "1":
            break
        time.sleep(2)
    time.sleep(3)
    after = collect_info()
    print("\n== 重启后状态 ==")
    print_info(after)
    shot = capture_fb0(
        args.out or os.path.join(DEFAULT_REPORT_DIR, "reboot-pass-" + datetime.now().strftime("%Y%m%d-%H%M%S")))
    if shot:
        print(f"截图判定: {shot.get('verdict')} nonzero={shot.get('nonzero_ratio')} rowdiff={shot.get('mean_rowdiff')}")
    read_data_w527()
    passed = after["props"].get("sys.boot_completed") == "1" and after["props"].get("sys.usb.state") == "adb"
    print("[PASS] reboot 后系统与 adb 正常" if passed else "[WARN] reboot 后状态异常，见上面信息")
    return 0 if passed else 1


def cmd_diag(args):
    if not device_online():
        print("[FAIL] 设备离线")
        return 1
    ensure_root()
    out = args.out or os.path.join(DEFAULT_REPORT_DIR, "diag-" + datetime.now().strftime("%Y%m%d-%H%M%S"))
    info = collect_info()
    print_info(info)
    rc, vintf, _ = sh("vintf", timeout=30)
    print("== VINTF ==")
    for line in vintf.splitlines()[-9:]:
        print("  " + line.replace("\r", ""))
    read_data_w527()
    collect_logs(out)
    with open(os.path.join(out, "info.txt"), "w", encoding="utf-8") as fh:
        fh.write(repr(info) + "\n\n" + vintf)
    print(f"[REPORT] 诊断报告: {out}")
    return 0


def cmd_deploy(args):
    if not device_online():
        print("[FAIL] 设备离线")
        return 1
    ensure_root()
    rc, _, err = sh("mount -o rw,remount /vendor")
    if rc != 0:
        print(f"[FAIL] remount /vendor: {err}")
        return 1
    src_root = args.dir or VENDOR_CONFIG
    files = []
    for base, _, names in os.walk(src_root):
        for name in names:
            full = os.path.join(base, name)
            rel = os.path.relpath(full, src_root)
            if rel == "README.md":
                continue
            files.append((full, rel))
    ok = True
    for full, rel in sorted(files):
        dst = "/vendor/" + rel.replace(os.sep, "/")
        rc, out, err = adb(["push", full, dst], timeout=30)
        if rc != 0:
            print(f"[FAIL] push {rel}: {err}")
            ok = False
            continue
        base = os.path.basename(full)
        if full.endswith(".sh") or base == "fsverity-noop":
            mode = "755"
        elif base in ("default.prop", "build.prop"):
            mode = "600"
        else:
            mode = "644"
        rc, _, err = sh(
            f"chmod {mode} {dst}; chown root:root {dst}; "
            f"chcon u:object_r:vendor_configs_file:s0 {dst}"
        )
        if rc != 0:
            print(f"[FAIL] attr {rel}: {err}")
            ok = False
            continue
        # 校验 sha
        _, lsum, _ = run(["sha256sum", full], timeout=10)
        lhash = lsum.split()[0] if lsum else ""
        rsum = sh_out(f"sha256sum {dst}")
        rhash = rsum.split()[0] if rsum else ""
        match = lhash == rhash
        print(f"[{'OK' if match else 'FAIL'}] {rel} sha={rhash[:12]}")
        ok = ok and match
    sh("sync")
    print("[OK] deploy 完成" if ok else "[FAIL] deploy 有错误")
    return 0 if ok else 1


def cmd_full_check(args):
    if not device_online():
        print("[FAIL] 设备离线")
        return 1
    ensure_root()
    info = collect_info()
    print_info(info)
    rc, out, _ = sh("vintf", timeout=30)
    summary = [ln for ln in out.splitlines() if "?" in ln or "VintfObject" in ln]
    print("== VINTF 摘要 ==")
    for ln in summary[-8:]:
        print("  " + ln.replace("\r", ""))
    res = capture_fb0("/tmp/w527-autocheck")
    if res and "error" not in res:
        print(f"== 画面 ==\n  verdict={res['verdict']} nonzero={res['nonzero_ratio']} rowdiff={res['mean_rowdiff']}")
    read_data_w527()
    return 0


def main():
    ap = argparse.ArgumentParser(description="W527 自动 debug 平台")
    sub = ap.add_subparsers(dest="cmd", required=True)

    p = sub.add_parser("wait", help="等待 adb 上线")
    p.add_argument("--timeout", type=int, default=90)
    p.set_defaults(func=cmd_wait)

    p = sub.add_parser("info", help="系统/USB/显示状态")
    p.set_defaults(func=cmd_info)

    p = sub.add_parser("shot", help="fb0 截图并判定黑屏/花屏/正常")
    p.add_argument("--out", default=None)
    p.add_argument("--no-root", action="store_true")
    p.set_defaults(func=cmd_shot)

    p = sub.add_parser("usb", help="USB 状态与 /data/w527 usbfix 日志")
    p.set_defaults(func=cmd_usb)

    p = sub.add_parser("logs", help="收集日志+截图到目录")
    p.add_argument("--out", default=None)
    p.set_defaults(func=cmd_logs)

    p = sub.add_parser("reboot-test", help="adb reboot 并验证自动恢复")
    p.add_argument("--timeout", type=int, default=150)
    p.add_argument("--boot-timeout", type=int, default=120)
    p.add_argument("--wait-cold", type=int, default=0, help="warm 失败后等待手动冷启动的秒数")
    p.add_argument("--out", default=None)
    p.set_defaults(func=cmd_reboot_test)

    p = sub.add_parser("diag", help="一键诊断报告")
    p.add_argument("--out", default=None)
    p.set_defaults(func=cmd_diag)

    p = sub.add_parser("deploy", help="推送 realdevice/vendor-config 到 /vendor")
    p.add_argument("--dir", default=None)
    p.set_defaults(func=cmd_deploy)

    p = sub.add_parser("full-check", help="信息+VINTF+截图+usb 日志")
    p.set_defaults(func=cmd_full_check)

    args = ap.parse_args()
    sys.exit(args.func(args))


if __name__ == "__main__":
    main()
