#!/usr/bin/env bash
# 构建 libw527_builtins.so：从 NDK builtins 静态库提取 float128 辅助函数并导出，
# 供 patchelf 加了 DT_NEEDED 的原厂 wpa_supplicant 解决 Android 12 GSI 的 __subtf3/__extenddftf2 缺失。
set -euo pipefail
NDK="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-${NDK:-}}}"
if [ -z "$NDK" ] && [ -n "${ANDROID_SDK_ROOT:-}" ]; then
    NDK=$(ls -d "$ANDROID_SDK_ROOT"/ndk/*/ 2>/dev/null | sort -V | tail -1 || true)
    NDK="${NDK%/}"
fi
[ -n "$NDK" ] || { echo "未找到 Android NDK：设置 ANDROID_NDK_HOME 或 ANDROID_SDK_ROOT" >&2; exit 1; }
[ -x "$NDK/bin/clang" ] || NDK="$NDK/toolchains/llvm/prebuilt/linux-x86_64"
[ -x "$NDK/bin/clang" ] || { echo "找不到 $NDK/bin/clang" >&2; exit 1; }
A=$(ls "$NDK"/lib/clang/*/lib/linux/libclang_rt.builtins-aarch64-android.a 2>/dev/null | sort -V | tail -1 || true)
[ -f "$A" ] || { echo "找不到 libclang_rt.builtins-aarch64-android.a（$NDK）" >&2; exit 1; }
HERE=$(cd "$(dirname "$0")" && pwd)
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT
cd "$WORK"
"$NDK/bin/llvm-ar" x "$A"
while read -r f; do
	[ -n "$f" ] || continue
	syms=$("$NDK/bin/llvm-readelf" -Ws "$f" | awk '$5=="GLOBAL" && $6=="HIDDEN" && $7!="UND" {print $8}' | sort -u)
	args=()
	for s in $syms; do args+=("--set-symbol-visibility=$s=default"); done
	[ ${#args[@]} -gt 0 ] && "$NDK/bin/llvm-objcopy" "${args[@]}" "$f"
done < "$HERE/objects.txt"
cat > sfp_handle_exceptions.c <<'CEOF'
/* 旧版 compiler-rt 软浮点异常回调，Android 12 GSI 的 builtins 不再导出 */
void __sfp_handle_exceptions(int exceptions)
{
	(void)exceptions;
}
CEOF
"$NDK/bin/clang" --target=aarch64-linux-android29 -fPIC -c sfp_handle_exceptions.c -o sfp_handle_exceptions.o
objs=$(tr '\n' ' ' < "$HERE/objects.txt")
"$NDK/bin/clang" --target=aarch64-linux-android29 -shared -nostdlib -fPIC \
	-Wl,--version-script="$HERE/w527_builtins.ver" $objs sfp_handle_exceptions.o \
	-Wl,-soname,libw527_builtins.so -o "$HERE/libw527_builtins.so"
echo "built $HERE/libw527_builtins.so"
