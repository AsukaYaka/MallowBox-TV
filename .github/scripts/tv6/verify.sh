#!/usr/bin/env bash
set -euo pipefail
apk=$1
"$ANDROID_HOME/build-tools/$BUILD_TOOLS/aapt" dump badging "$apk" > "$RUNNER_TEMP/badging"
grep "^package: name='com.appshub.bettbox.tv6'" "$RUNNER_TEMP/badging"
grep -Fx "sdkVersion:'23'" "$RUNNER_TEMP/badging"
grep -Fx "native-code: 'armeabi-v7a'" "$RUNNER_TEMP/badging"
grep '^leanback-launchable-activity:' "$RUNNER_TEMP/badging"

mkdir -p "$RUNNER_TEMP/inspect"
unzip -q "$apk" 'lib/*/*.so' -d "$RUNNER_TEMP/inspect"
cd "$RUNNER_TEMP/inspect/lib/armeabi-v7a"
for f in libflutter.so libapp.so libmeta.so libcore.so libcode_forge.so; do
  test -s "$f"
done
for f in *.so; do
  file "$f"
  readelf -h "$f" | grep -qE 'Class: +ELF32'
  readelf -h "$f" | grep -qE 'Machine: +ARM$'
done
readelf -d libcore.so | grep 'Shared library: \[libmeta.so\]'
