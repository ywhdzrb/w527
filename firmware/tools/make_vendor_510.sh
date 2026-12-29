#!/bin/bash
# 基于原厂 vendor.bin 生成 5.10 可用的 vendor 分区镜像：
# 替换 pvrsrvkm.ko 为 5.10 版、部署 rgx.fw/rgx.sh 固件，保持文件 SELinux context，并用 vendor key 重签 AVB hashtree。
# 用法: make_vendor_510.sh [stock vendor.bin] [out vendor.img]
set -e

STOCK="${1:-${W527_BACKUP:-$HOME/W527-root}/partitions/vendor.bin}"
OUT="${2:-$(cd "$(dirname "$0")/../.." && pwd)/root/images/vendor-5.10-full32.img}"
ROOT="${W527_ROOT:-$(cd "$(dirname "$0")/../../root" && pwd)}"
KEY="${W527_VENDOR_KEY:-$ROOT/tools/keys/rsa4096_vendor.pem}"
KO="${W527_GPU_KO:-$(cd "$(dirname "$0")/../.." && pwd)/drivers/gpu-rogue/out/pvrsrvkm-1.11@5471373-5.10.245.ko}"
FWDIR="${W527_GPU_FW:-$(cd "$(dirname "$0")/../.." && pwd)/drivers/gpu-rogue/firmware}"
PART_SIZE=419430400
DATA_SIZE=412729344   # 原厂 vendor.bin 的 AVB Original image size（100764 * 4096）

[[ -f "$STOCK" ]] || { echo "找不到原厂 vendor.bin：$STOCK（放到 \$W527_BACKUP/partitions/vendor.bin，或传入路径/设置 W527_BACKUP）" >&2; exit 1; }
[[ -f "$KEY" && -f "$KO" ]] || { echo "missing key/ko: $KEY $KO"; exit 1; }
[[ -f "$FWDIR/rgx.fw.22.102.54.38" && -f "$FWDIR/rgx.sh.22.102.54.38" ]] || { echo "missing gpu firmware in $FWDIR"; exit 1; }

WORK=$(mktemp -d "${TMPDIR:-/tmp}/vendor510.XXXXXX")
trap 'rm -rf "$WORK"' EXIT
IMG="$WORK/vendor.img"

head -c "$DATA_SIZE" "$STOCK" > "$IMG"

printf 'u:object_r:vendor_file:s0\0' > "$WORK/xattr.bin"
set_meta() {
  local path="$1"
  debugfs -w -R "set_inode_field $path mode 0100644" "$IMG" >/dev/null 2>&1
  debugfs -w -R "set_inode_field $path uid 0" "$IMG" >/dev/null 2>&1
  debugfs -w -R "set_inode_field $path gid 0" "$IMG" >/dev/null 2>&1
  debugfs -w -R "ea_set -f $WORK/xattr.bin $path security.selinux" "$IMG" >/dev/null 2>&1 || true
}

# 1) 替换 GPU 内核模块
debugfs -w -R "rm /lib/modules/pvrsrvkm.ko" "$IMG" >/dev/null 2>&1
debugfs -w -R "write $KO /lib/modules/pvrsrvkm.ko" "$IMG" >/dev/null 2>&1
set_meta /lib/modules/pvrsrvkm.ko

# 2) 替换原厂 signed 固件符号链接并部署 5.10 DDK 的 rgx.fw / rgx.sh
debugfs -w -R "rm /firmware/rgx.fw.22.102.54.38" "$IMG" >/dev/null 2>&1
debugfs -w -R "write $FWDIR/rgx.fw.22.102.54.38 /firmware/rgx.fw.22.102.54.38" "$IMG" >/dev/null 2>&1
set_meta /firmware/rgx.fw.22.102.54.38
debugfs -w -R "rm /firmware/rgx.sh.22.102.54.38" "$IMG" >/dev/null 2>&1 || true
debugfs -w -R "write $FWDIR/rgx.sh.22.102.54.38 /firmware/rgx.sh.22.102.54.38" "$IMG" >/dev/null 2>&1
set_meta /firmware/rgx.sh.22.102.54.38

# 2.5) 清理 vendor init rc 中原厂 4.14 .ko 的 insmod 行（5.10 对应驱动已内建；保留 pvrsrvkm.ko）
printf 'u:object_r:vendor_configs_file:s0\0' > "$WORK/xattr-cfg.bin"
mkdir -p "$WORK/etc-root"
debugfs -R "rdump /etc/init $WORK/etc-root" "$IMG" >/dev/null 2>&1
python3 - "$WORK/etc-root/init" "$WORK/rc-list.txt" <<'PY'
import pathlib, sys
root = pathlib.Path(sys.argv[1]); out = pathlib.Path(sys.argv[2])
changed = []
for f in sorted(root.rglob('*')):
    if not f.is_file(): continue
    try:
        lines = f.read_text(errors='ignore').splitlines(keepends=True)
    except Exception:
        continue
    new = [l for l in lines if not ('insmod' in l and '.ko' in l and 'pvrsrvkm.ko' not in l)]
    if new == lines: continue
    rel = '/etc/init/' + f.relative_to(root).as_posix()
    patched = pathlib.Path(str(f) + '.patched')
    patched.write_text(''.join(new))
    changed.append((rel, str(patched)))
out.write_text('\n'.join('%s\t%s' % x for x in changed) + ('\n' if changed else ''))
print('patched rc files:', len(changed))
PY
while IFS=$'\t' read -r rel patched; do
  [ -n "$rel" ] || continue
  debugfs -w -R "rm $rel" "$IMG" >/dev/null 2>&1
  debugfs -w -R "write $patched $rel" "$IMG" >/dev/null 2>&1
  debugfs -w -R "set_inode_field $rel mode 0100644" "$IMG" >/dev/null 2>&1
  debugfs -w -R "set_inode_field $rel uid 0" "$IMG" >/dev/null 2>&1
  debugfs -w -R "set_inode_field $rel gid 0" "$IMG" >/dev/null 2>&1
  debugfs -w -R "ea_set -f $WORK/xattr-cfg.bin $rel security.selinux" "$IMG" >/dev/null 2>&1 || true
done < "$WORK/rc-list.txt"

# debugfs 修改后修复位图/校验和（e2fsck 返回 1 表示已修复）
e2fsck -fy "$IMG" >/dev/null 2>&1 || rc=$?
[[ "${rc:-0}" -le 1 ]] || { echo "e2fsck repair failed: $rc"; exit 1; }
e2fsck -fn "$IMG" >/dev/null

# 校验文件系统与内容
SIZE=$(stat -c %s "$IMG")
[[ "$SIZE" -eq "$DATA_SIZE" ]] || { echo "unexpected data image size: $SIZE"; exit 1; }
debugfs -R "stat /lib/modules/pvrsrvkm.ko" "$IMG" 2>/dev/null | grep -E 'Size:|Mode:' | head -2
debugfs -R "stat /firmware/rgx.fw.22.102.54.38" "$IMG" 2>/dev/null | grep -E 'Size:|Mode:' | head -2
debugfs -R "stat /firmware/rgx.sh.22.102.54.38" "$IMG" 2>/dev/null | grep -E 'Size:|Mode:' | head -2
debugfs -R "ea_list /lib/modules/pvrsrvkm.ko" "$IMG" 2>/dev/null | head -3

# 3) 用 vendor key 重新生成 dm-verity hashtree + FEC + AVB footer
FEC_ARGS=(--fec_num_roots 2)
if ! command -v fec >/dev/null 2>&1; then
  echo "[warn] fec tool not found; building hashtree without FEC" >&2
  FEC_ARGS=(--do_not_generate_fec)
fi
avbtool add_hashtree_footer \
  --image "$IMG" \
  --partition_size "$PART_SIZE" \
  --partition_name vendor \
  --key "$KEY" \
  --algorithm SHA256_RSA4096 \
  --hash_algorithm sha1 \
  "${FEC_ARGS[@]}" \
  --salt "$(openssl rand -hex 32)"

mv "$IMG" "$OUT"
ls -l "$OUT"
avbtool info_image --image "$OUT" | grep -E "Image size|Original|VBMeta offset|Public key|Partition Name|Hash Algorithm|FEC num roots" | head -8
