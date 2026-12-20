#!/usr/bin/env bash
# 构建 libw527_builtins.so：从 NDK builtins 静态库提取 float128 辅助函数并导出，
# 供 patchelf 加了 DT_NEEDED 的原厂 wpa_supplicant 解决 Android 12 GSI 的 __subtf3/__extenddftf2 缺失。
set -euo pipefail
NDK=${NDK:-$HOME/android-sdk/ndk/28.2.13676358/toolchains/llvm/prebuilt/linux-x86_64}
A=$NDK/lib/clang/19/lib/linux/libclang_rt.builtins-aarch64-android.a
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
