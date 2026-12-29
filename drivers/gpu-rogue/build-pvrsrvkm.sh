#!/bin/bash
# 在 5.10 内核下构建展讯 sharkl5 (SC9863A GE8322) PowerVR Rogue pvrsrvkm.ko
set -e
HERE="$(cd "$(dirname "$0")" && pwd)"
K5="${KERNEL_5_10:-$HERE/../../kernel-5.10}"
[ -d "$K5" ] || { echo "找不到 5.10 内核源码树：$K5（克隆 ywhdzrb/kernel_common 的 w527-full32 分支，或设置 KERNEL_5_10）" >&2; exit 1; }
cd "$HERE/driver/build/linux/sharkl5_android"
PATH="$HERE/build-env/fake-jdk/bin:$PATH" JAVA_HOME="$HERE/build-env/fake-jdk" \
make BOARD_NAME=sharkl5 ARCH=arm64 TARGET_DEVICE=sharkl5 \
  ANDROID_ROOT="$HERE/build-env/fake-android" OUT_DIR="$HERE/build-env/fake-android/out" \
  PLATFORM_VERSION=9 PLATFORM_VERSION_CODENAME=REL \
  NDK_ROOT="$HERE/build-env/fake-android/ndk" \
  KERNELDIR="$K5" CROSS_COMPILE=aarch64-linux-gnu- KERNEL_CC=clang \
  PVRSRV_FORCE_SLOWER_VMAP_ON_64BIT_BUILDS=1 SUPPORT_DMA_FENCE=1 \
  FEATURE_PVR_DVFS=1 "$@"
