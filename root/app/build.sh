#!/bin/bash
# 构建 W527 临时 root 工具 APK
# 依赖：android-sdk（android.jar / d8 / apksigner / zipalign）、apktool 解包产物
# 注意：base.apk、libpoc_patched.so、debug.keystore 为本地解包/构建输入，不随仓库分发
set -e

SDK="$HOME/android-sdk"
BT="$SDK/build-tools/37.0.0"
JAR="$SDK/platforms/android-34/android.jar"
KEYSTORE="$(dirname "$0")/debug.keystore"
OUT="app-signed.apk"

cd "$(dirname "$0")"

# 1. Java 编译
rm -rf build/classes build/dex
mkdir -p build/classes build/dex
javac --release 8 -classpath "$JAR" -d build/classes src/com/ex/ss/MainActivity.java

# 2. 转 dex
"$BT/d8" --lib "$JAR" --min-api 23 --output build/dex build/classes/com/ex/ss/*.class

# 3. 用原版 APK 当壳，替换 dex / so / 脚本
cp base.apk out.apk
zip -q -d out.apk "META-INF/*" classes.dex classes2.dex lib/arm64-v8a/libpoc.so
zip -q -j out.apk build/dex/classes.dex
mkdir -p stage/lib/arm64-v8a stage/assets
cp libpoc_patched.so stage/lib/arm64-v8a/libpoc.so
cp assets/magisk-poc.sh stage/assets/
(cd stage && zip -q ../out.apk lib/arm64-v8a/libpoc.so assets/magisk-poc.sh)

# 4. 对齐 + 签名
"$BT/zipalign" -f 4 out.apk aligned.apk
"$BT/apksigner" sign --ks "$KEYSTORE" --ks-pass pass:android --key-pass pass:android \
    --out "$OUT" aligned.apk

echo "built: $OUT"
