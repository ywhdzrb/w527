#!/bin/bash
# 用原厂 boot.img 头 + 自定义 kernel Image 生成 boot 镜像并做 AVB 重签。
# 用法: make_boot.sh <kernel-Image> <out.img>
# 依赖: avbtool、原厂 boot.bin、rsa4096_boot.pem
set -e

KERNEL="${1:?usage: make_boot.sh <kernel-Image> <out.img>}"
OUT="${2:?usage: make_boot.sh <kernel-Image> <out.img>}"
ROOT="${W527_ROOT:-$(cd "$(dirname "$0")/../../root" && pwd)}"
STOCK="$ROOT/images/boot.img"
KEY="${W527_KEY:-$ROOT/tools/keys/rsa4096_boot.pem}"
PART_SIZE=36700160   # boot 分区 35MiB
PAGE=2048

[[ -f "$KERNEL" ]] || { echo "kernel not found: $KERNEL"; exit 1; }

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

# 原厂头（第一页），只改 kernel_size
dd if="$STOCK" of="$TMP/boot.img" bs=1 count=$PAGE status=none
python3 - "$TMP/boot.img" "$KERNEL" <<'PY'
import struct, sys, os
hdr_path, kernel_path = sys.argv[1], sys.argv[2]
d = bytearray(open(hdr_path, 'rb').read())
ksize = os.path.getsize(kernel_path)
page = struct.unpack_from('<I', d, 36)[0]
assert page == 2048
struct.pack_into('<I', d, 8, ksize)          # kernel_size
struct.pack_into('<I', d, 16, 0)             # ramdisk_size（本机 U-Boot 不加载）
open(hdr_path, 'wb').write(d)
# 追加 kernel，补齐到页
with open(kernel_path, 'rb') as f:
    k = f.read()
pad = (-len(k)) % page
with open(hdr_path, 'ab') as f:
    f.write(k)
    f.write(b'\x00' * pad)
print(f'kernel={ksize} image={os.path.getsize(hdr_path)}')
PY

avbtool add_hash_footer \
  --image "$TMP/boot.img" \
  --partition_size "$PART_SIZE" \
  --partition_name boot \
  --key "$KEY" \
  --algorithm SHA256_RSA4096 \
  --salt "$(openssl rand -hex 32)"

mv "$TMP/boot.img" "$OUT"
ls -l "$OUT"
avbtool info_image --image "$OUT" | grep -E "Image size|Original|Public key|Partition Name|Digest" | head -6
