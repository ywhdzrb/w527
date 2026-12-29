#!/bin/bash
# 生成带 ramdisk 的 boot 镜像并 AVB 重签。
# 用法: make_boot_ramdisk.sh <kernel-Image> <ramdisk.gz> <out.img>
set -e
KERNEL="${1:?usage: make_boot_ramdisk.sh <kernel-Image> <ramdisk.gz> <out.img>}"
RAMDISK="${2:?usage: make_boot_ramdisk.sh <kernel-Image> <ramdisk.gz> <out.img>}"
OUT="${3:?usage: make_boot_ramdisk.sh <kernel-Image> <ramdisk.gz> <out.img>}"
ROOT="${W527_ROOT:-$(cd "$(dirname "$0")/../../root" && pwd)}"
STOCK="$ROOT/images/boot.img"
KEY="${W527_KEY:-$ROOT/tools/keys/rsa4096_boot.pem}"
PART_SIZE=36700160
PAGE=2048

[[ -f "$KERNEL" ]] || { echo "kernel not found: $KERNEL"; exit 1; }
[[ -f "$RAMDISK" ]] || { echo "ramdisk not found: $RAMDISK"; exit 1; }

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

dd if="$STOCK" of="$TMP/boot.img" bs=1 count=$PAGE status=none
python3 - "$TMP/boot.img" "$KERNEL" "$RAMDISK" <<'PY'
import struct, sys, os
hdr, kernel_path, ramdisk_path = sys.argv[1], sys.argv[2], sys.argv[3]
d = bytearray(open(hdr, 'rb').read())
page = struct.unpack_from('<I', d, 36)[0]
assert page == 2048
ksize = os.path.getsize(kernel_path)
rsize = os.path.getsize(ramdisk_path)
struct.pack_into('<I', d, 8, ksize)            # kernel_size
struct.pack_into('<I', d, 16, rsize)           # ramdisk_size
struct.pack_into('<I', d, 20, 0x05400000)      # ramdisk_addr（沿用原厂）
open(hdr, 'wb').write(d)

def pad(n):
    return (-n) % page

with open(hdr, 'ab') as f:
    k = open(kernel_path, 'rb').read()
    f.write(k); f.write(b'\x00' * pad(len(k)))
    r = open(ramdisk_path, 'rb').read()
    f.write(r); f.write(b'\x00' * pad(len(r)))
print(f'kernel={ksize} ramdisk={rsize} image={os.path.getsize(hdr)}')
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
