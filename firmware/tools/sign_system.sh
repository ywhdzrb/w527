#!/bin/bash
# 给 system 镜像加 AVB hashtree footer 并签名（换整盘时用）。
# 用法: sign_system.sh <system.img> <out.img>
set -e
IMG="${1:?usage: sign_system.sh <system.img> <out.img>}"
OUT="${2:?usage: sign_system.sh <system.img> <out.img>}"
KEY="${W527_ROOT:-$(cd "$(dirname "$0")/../../root" && pwd)}/tools/keys/rsa4096_system.pem"
PART_SIZE=5242880000   # system 分区 5000MiB

avbtool add_hashtree_footer \
  --image "$IMG" \
  --partition_size "$PART_SIZE" \
  --partition_name system \
  --key "$KEY" \
  --algorithm SHA256_RSA4096 \
  --salt "$(openssl rand -hex 32)" \
  --do_not_generate_fec

mv "$IMG" "$OUT"
ls -l "$OUT"
avbtool info_image --image "$OUT" | grep -E "Image size|Original|Public key|Partition Name|Root Digest" | head -6
