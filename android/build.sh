#!/usr/bin/env bash
set -euo pipefail
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SRC="$SCRIPT_DIR/app/src/main"
BUILD="$SCRIPT_DIR/build"
BT="${ANDROID_HOME:-/opt/android-sdk}/build-tools/35.0.0"
ANDROID_JAR="${ANDROID_HOME:-/opt/android-sdk}/platforms/android-35/android.jar"
KEYSTORE="${KEYSTORE:-$SCRIPT_DIR/debug.p12}"
OUT_APK="$SCRIPT_DIR/GKPro_Handball_Analysis.apk"

rm -rf "$BUILD"
mkdir -p "$BUILD/gen" "$BUILD/obj" "$BUILD/dex"

"$BT/aapt2" compile --dir "$SRC/res" -o "$BUILD/compiled_res.zip"
"$BT/aapt2" link -I "$ANDROID_JAR" --manifest "$SRC/AndroidManifest.xml" -A "$SRC/assets" --java "$BUILD/gen" -o "$BUILD/unaligned.apk" "$BUILD/compiled_res.zip"
javac --release 11 -classpath "$ANDROID_JAR" -d "$BUILD/obj" "$BUILD/gen/com/gkpro/handball/R.java" "$SRC/java/com/gkpro/handball/MainActivity.java"
"$BT/d8" --lib "$ANDROID_JAR" --min-api 24 --output "$BUILD/dex" $(find "$BUILD/obj" -name '*.class')
(cd "$BUILD/dex" && zip -q "$BUILD/unaligned.apk" classes.dex)
"$BT/zipalign" -f -p 4 "$BUILD/unaligned.apk" "$BUILD/aligned.apk"

if [ ! -f "$KEYSTORE" ]; then
  keytool -genkeypair -keystore "$KEYSTORE" -storetype PKCS12 -alias gkpro -keyalg RSA -keysize 2048 -validity 10000 -storepass gkpro2026 -keypass gkpro2026 -dname "CN=GK Pro, O=GKPro, C=EG"
fi

"$BT/apksigner" sign --ks "$KEYSTORE" --ks-pass pass:gkpro2026 --ks-key-alias gkpro --key-pass pass:gkpro2026 --out "$OUT_APK" "$BUILD/aligned.apk"
"$BT/apksigner" verify "$OUT_APK"
echo "Built: $OUT_APK"
