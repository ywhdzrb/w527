#!/usr/bin/env bash
# 构建 WatchRemote APK（零第三方依赖）
set -euo pipefail
cd "$(dirname "$0")"
SDK="${ANDROID_SDK_ROOT:-$HOME/android-sdk}"
AJ="$SDK/platforms/android-34/android.jar"
BT="$SDK/build-tools/37.0.0"
rm -rf out dex unsigned.apk watchremote.apk
mkdir -p out dex
javac -source 8 -target 8 -nowarn -bootclasspath "$AJ" -d out $(find src -name '*.java')
"$BT/d8" --lib "$AJ" --min-api 21 --output dex $(find out -name '*.class')
"$BT/aapt" package -f -M AndroidManifest.xml -I "$AJ" -F unsigned.apk
(cd dex && zip -q -u ../unsigned.apk classes.dex)
[ -f debug.keystore ] || keytool -genkeypair -keystore debug.keystore \
    -alias androiddebugkey -storepass android -keypass android \
    -keyalg RSA -keysize 2048 -validity 10000 \
    -dname "CN=Android Debug,O=Android,C=US"
"$BT/apksigner" sign --ks debug.keystore --ks-pass pass:android --key-pass pass:android --v1-signing-enabled true --v2-signing-enabled true --out watchremote.apk unsigned.apk
"$BT/apksigner" verify -v watchremote.apk | head -3
echo "产物：$(pwd)/watchremote.apk"
