#!/usr/bin/env bash
# 馋停 - 免 Gradle 构建脚本（aapt2 + javac + d8 + zipalign + apksigner）
# 本地构建：自动使用 /usr/lib/android-sdk 与本机 Android 平台 jar
# GitHub Actions：由工作流注入 ANDROID_HOME（含 build-tools/34.0.0 与 platforms/android-34）
set -euo pipefail

if [ -n "${ANDROID_HOME:-}" ]; then
  BUILD_TOOLS="${BUILD_TOOLS:-$ANDROID_HOME/build-tools/34.0.0}"
  PLATFORM="${PLATFORM:-$ANDROID_HOME/platforms/android-34/android.jar}"
  D8_JAR="${D8_JAR:-$BUILD_TOOLS/lib/d8.jar}"
  APKSIGNER_JAR="${APKSIGNER_JAR:-$BUILD_TOOLS/lib/apksigner.jar}"
else
  BUILD_TOOLS="${BUILD_TOOLS:-/usr/lib/android-sdk/build-tools/debian}"
  PLATFORM="${PLATFORM:-/tmp/btx/plat/android-34/android.jar}"
  D8_JAR="${D8_JAR:-/tmp/btx/android-14/lib/d8.jar}"
  APKSIGNER_JAR="${APKSIGNER_JAR:-/usr/share/java/apksigner.jar}"
fi

: "${KS_PATH:?请设置 KS_PATH（签名密钥）}"
: "${KS_PASS:?请设置 KS_PASS}"
: "${KEY_ALIAS:?请设置 KEY_ALIAS}"
: "${KEY_PASS:?请设置 KEY_PASS}"

ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/app/src/main"
OUT="$ROOT/build"
NAME="${OUT_NAME:-crave-pause.apk}"

rm -rf "$OUT"
mkdir -p "$OUT/res" "$OUT/gen" "$OUT/classes" "$OUT/dex"

echo "==> 1/6 编译资源"
"$BUILD_TOOLS/aapt2" compile --dir "$APP/res" -o "$OUT/res.zip"

echo "==> 2/6 链接资源"
"$BUILD_TOOLS/aapt2" link \
  -o "$OUT/base.apk" -I "$PLATFORM" \
  --manifest "$APP/AndroidManifest.xml" \
  -A "$APP/assets" --java "$OUT/gen" \
  --min-sdk-version 24 --target-sdk-version 34 \
  "$OUT/res.zip"

echo "==> 3/6 编译 Java"
javac -source 8 -target 8 -bootclasspath "$PLATFORM" -classpath "$PLATFORM" \
  -d "$OUT/classes" $(find "$APP/java" "$OUT/gen" -name "*.java")

echo "==> 4/6 转 dex"
java -cp "$D8_JAR" com.android.tools.r8.D8 \
  --lib "$PLATFORM" --min-api 24 --output "$OUT/dex" $(find "$OUT/classes" -name "*.class")

echo "==> 5/6 打包 + 对齐"
cp "$OUT/base.apk" "$OUT/unsigned.apk"
(cd "$OUT" && zip -q -j unsigned.apk dex/classes.dex)
"$BUILD_TOOLS/zipalign" -f -p 4 "$OUT/unsigned.apk" "$OUT/aligned.apk"

echo "==> 6/6 签名"
java -jar "$APKSIGNER_JAR" sign \
  --ks "$KS_PATH" --ks-pass "pass:$KS_PASS" \
  --ks-key-alias "$KEY_ALIAS" --key-pass "pass:$KEY_PASS" \
  --min-sdk-version 24 --v1-signing-enabled true --v2-signing-enabled true \
  --out "$OUT/$NAME" "$OUT/aligned.apk"

echo
echo "完成: $OUT/$NAME"
java -jar "$APKSIGNER_JAR" verify --min-sdk-version 24 "$OUT/$NAME" \
  && echo "签名校验通过"
