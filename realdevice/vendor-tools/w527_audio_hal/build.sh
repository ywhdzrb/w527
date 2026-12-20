#!/usr/bin/env bash
# 构建 W527 primary audio HAL（64 位）：android.hardware.audio.legacy@6.0-impl.ranchu
# 通过 hw_get_module_by_class("audio", "primary") 加载 audio.primary.<variant>.so。
set -euo pipefail
NDK=${NDK:-$HOME/android-sdk/ndk/28.2.13676358/toolchains/llvm/prebuilt/linux-x86_64}
HERE=$(cd "$(dirname "$0")" && pwd)
"$NDK/bin/clang" --target=aarch64-linux-android29 -shared -fPIC -O2 -Wall \
	-I"$HERE/include" \
	"$HERE/audio_primary_w527.c" \
	-Wl,-soname,audio.primary.uws6152_1h10_go.so \
	-llog -o "$HERE/audio.primary.uws6152_1h10_go.so"
echo "built $HERE/audio.primary.uws6152_1h10_go.so"
