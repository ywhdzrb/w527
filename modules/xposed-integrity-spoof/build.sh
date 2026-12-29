#!/usr/bin/env bash
# 构建 IntegritySpoof 模块 APK
#
# 依赖：Android SDK（ANDROID_SDK_ROOT 下的 platforms/android-34 与 build-tools）、JDK 11+
# 产物：integrityspoof.apk
#
# 注意：Xposed API 只在编译期使用（stub），不会打进 dex，
# 运行时由 LSPosed 提供真实实现。所以 stub 的方法签名必须与真实 API 完全一致。

set -euo pipefail

cd "$(dirname "$0")"

SDK="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
[ -n "$SDK" ] || { echo "未设置 ANDROID_SDK_ROOT（Android SDK 根目录）" >&2; exit 1; }
AJ="$SDK/platforms/android-34/android.jar"
[ -f "$AJ" ] || { echo "找不到 $AJ（需要 platforms/android-34）" >&2; exit 1; }
BT=$(ls -d "$SDK"/build-tools/*/ 2>/dev/null | sort -V | tail -1 || true)
BT="${BT%/}"
[ -x "$BT/d8" ] || { echo "找不到 build-tools（$SDK/build-tools）" >&2; exit 1; }

rm -rf stub_classes out dex module.jar base.apk unsigned.apk integrityspoof.apk
mkdir -p dex

javac -source 8 -target 8 -nowarn -d stub_classes $(find stub -name '*.java')
javac -source 8 -target 8 -nowarn -cp "$AJ:stub_classes" -d out $(find src -name '*.java')

jar cf module.jar -C out .
# d8 会对缺失的 Xposed 类告警，属正常（框架运行时提供）
"$BT/d8" --lib "$AJ" --min-api 21 --output dex module.jar 2>&1 | grep -v 'was not found' || true

"$BT/aapt" package -f -M AndroidManifest.xml -I "$AJ" -A assets -F base.apk
cp -f base.apk unsigned.apk
(cd dex && zip -q -u ../unsigned.apk classes.dex)

[ -f debug.keystore ] || keytool -genkeypair -keystore debug.keystore \
    -alias androiddebugkey -storepass android -keypass android \
    -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Android Debug,O=Android,C=US"

"$BT/apksigner" sign --ks debug.keystore --ks-pass pass:android --key-pass pass:android \
    --v1-signing-enabled true --v2-signing-enabled true \
    --out integrityspoof.apk unsigned.apk

"$BT/apksigner" verify -v integrityspoof.apk | head -4
echo "产物：$(pwd)/integrityspoof.apk"
