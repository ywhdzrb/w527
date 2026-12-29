#!/usr/bin/env bash
# 构建 W527 primary audio HAL（64 位）：android.hardware.audio.legacy@6.0-impl.ranchu
# 通过 hw_get_module_by_class("audio", "primary") 加载 audio.primary.<variant>.so。
set -euo pipefail
NDK="${ANDROID_NDK_HOME:-${ANDROID_NDK_ROOT:-${NDK:-}}}"
if [ -z "$NDK" ] && [ -n "${ANDROID_SDK_ROOT:-}" ]; then
    NDK=$(ls -d "$ANDROID_SDK_ROOT"/ndk/*/ 2>/dev/null | sort -V | tail -1 || true)
    NDK="${NDK%/}"
fi
[ -n "$NDK" ] || { echo "未找到 Android NDK：设置 ANDROID_NDK_HOME 或 ANDROID_SDK_ROOT" >&2; exit 1; }
[ -x "$NDK/bin/clang" ] || NDK="$NDK/toolchains/llvm/prebuilt/linux-x86_64"
[ -x "$NDK/bin/clang" ] || { echo "找不到 $NDK/bin/clang" >&2; exit 1; }
HERE=$(cd "$(dirname "$0")" && pwd)
"$NDK/bin/clang" --target=aarch64-linux-android29 -shared -fPIC -O2 -Wall \
	-I"$HERE/include" \
	"$HERE/audio_primary_w527.c" \
	-Wl,-soname,audio.primary.uws6152_1h10_go.so \
	-llog -o "$HERE/audio.primary.uws6152_1h10_go.so"
echo "built $HERE/audio.primary.uws6152_1h10_go.so"
