#!/usr/bin/env python3
"""分析 psdump 抓取的 0x9efc0000 pstore 区域（256KB）。"""
import struct
import sys
import zlib

ZONES = [0x0, 0x9600, 0x12C00, 0x1C200, 0x25800]
CONSOLE = 0x2EE00
PMSG = 0x36E00
SIG = 0x43474244


def main(path: str) -> int:
    data = open(path, "rb").read()
    print(f"文件大小: {len(data)}")

    for i, off in enumerate(ZONES):
        if off + 12 > len(data):
            break
        sig, start, size = struct.unpack_from("<Iii", data, off)
        print(f"zone{i} @0x{off:x}: sig=0x{sig:08x} start={start} size={size}")

    for name, off in (("console", CONSOLE), ("pmsg", PMSG)):
        if off + 12 <= len(data):
            sig, start, size = struct.unpack_from("<Iii", data, off)
            print(f"{name} @0x{off:x}: sig=0x{sig:08x} start={start} size={size}")

    # 明文扫描
    for key in (b"Linux version", b"EARLYLOG", b"sc27xx", b"5.10.272", b"ramoops"):
        pos = 0
        hits = 0
        while True:
            pos = data.find(key, pos)
            if pos < 0 or hits >= 8:
                break
            s = data[max(0, pos - 40):pos + 160].decode("utf-8", "replace")
            s = s.replace("\n", "\\n")
            print(f"[明文] 0x{pos:x} {key.decode()}: {s[:180]}")
            pos += 1
            hits += 1

    # 每个 zone 尝试解压（数据从 zone+12 开始）
    for i, off in enumerate(ZONES):
        if off + 12 > len(data):
            break
        sig, start, size = struct.unpack_from("<Iii", data, off)
        blob = data[off + 12:off + 0x9600]
        if not blob.strip(b"\x00"):
            continue
        for label, wbits in (("raw-deflate", -15), ("zlib", 15)):
            try:
                out = zlib.decompress(blob, wbits)
            except Exception:
                continue
            text = out.decode("utf-8", "replace")
            print(f"[解压 zone{i} {label}] {len(out)} 字节:")
            print(text[:3000])
            break


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
