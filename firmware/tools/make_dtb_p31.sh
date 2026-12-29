#!/bin/bash
# 把 5.10 DTB 打包成 p31 分区镜像：SPRD dt_table 容器（FDT@0x800，FDT 区 0x20000）+ AVB hash footer
# 用法: make_dtb_p31.sh <input.dtb> <out-dtb-p31.img>
set -e

DTB="${1:?usage: make_dtb_p31.sh <dtb> <out.img>}"
OUT="${2:?usage: make_dtb_p31.sh <dtb> <out.img>}"
ROOT="${W527_ROOT:-$(cd "$(dirname "$0")/../../root" && pwd)}"
KEY="${W527_KEY:-$ROOT/tools/keys/rsa4096_boot.pem}"
PART_SIZE=8388608       # p31 dtb 分区 8MiB
FDT_OFFSET=0x800
FDT_AREA=0x20000        # 与原厂 dt_entry.size 一致，AVB Original image size = 0x20800

[[ -f "$DTB" ]] || { echo "dtb not found: $DTB"; exit 1; }

TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

python3 - "$DTB" "$TMP/dtb.img" <<'PY'
import struct, sys, os
src, dst = sys.argv[1], sys.argv[2]
fdt = open(src, 'rb').read()
assert fdt[:4] == b'\xd0\x0d\xfe\xed', 'input is not an FDT'
assert len(fdt) <= 0x20000, f'FDT too large for 0x20000 area: {len(fdt)}'
img = bytearray(0x20800)
# SPRD dt_table: magic 'SPRD', version 1, num_entries 1
struct.pack_into('<III', img, 0, 0x44525053, 1, 1)
# entry: platform_id=0x1808, variant_id=1, soc_rev=0x20000, offset=0x800, size=0x20000
struct.pack_into('<IIIII', img, 12, 0x1808, 1, 0x20000, 0x800, 0x20000)
img[0x800:0x800 + len(fdt)] = fdt
open(dst, 'wb').write(img)
print(f'fdt={len(fdt)} container={len(img)}')
PY

avbtool add_hash_footer \
  --image "$TMP/dtb.img" \
  --partition_size "$PART_SIZE" \
  --partition_name dtb \
  --key "$KEY" \
  --algorithm SHA256_RSA4096 \
  --salt "$(openssl rand -hex 32)"

mv "$TMP/dtb.img" "$OUT"
ls -l "$OUT"
avbtool info_image --image "$OUT" | grep -E "Image size|Original|VBMeta offset|Public key|Partition Name|Digest" | head -8
