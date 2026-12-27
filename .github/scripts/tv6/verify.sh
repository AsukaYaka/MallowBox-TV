#!/usr/bin/env bash
set -euo pipefail
apk=$1
case "${2:-armeabi-v7a}" in
  armeabi-v7a|arm64-v8a) abis=("${2:-armeabi-v7a}") ;;
  universal) abis=(arm64-v8a armeabi-v7a) ;;
  *) exit 2 ;;
esac

work=$(mktemp -d "$RUNNER_TEMP/inspect.XXXXXXXX")
"$ANDROID_HOME/build-tools/$BUILD_TOOLS/aapt" dump badging "$apk" > "$work/badging"
version=$(awk '/^version:/ {print $2}' pubspec.yaml)
grep -F "package: name='io.github.asukayaka.mallowbox.tv' versionCode='${version#*+}' versionName='${version%+*}'" "$work/badging"
grep -Fx "application-label:'MallowBox TV'" "$work/badging"
grep -Fx "sdkVersion:'23'" "$work/badging"
grep '^leanback-launchable-activity:' "$work/badging"

unzip -q "$apk" 'lib/*/*.so' -d "$work"
diff -u <(printf '%s\n' "${abis[@]}" | sort) <(find "$work/lib" -mindepth 1 -maxdepth 1 -type d -printf '%f\n' | sort)
for abi in "${abis[@]}"; do
  cd "$work/lib/$abi"
  case "$abi" in
    armeabi-v7a) class=ELF32 machine=ARM ;;
    arm64-v8a) class=ELF64 machine=AArch64 ;;
  esac
  for f in libflutter.so libapp.so libmeta.so libcore.so libcode_forge.so; do
    test -s "$f"
  done
  for f in *.so; do
    file "$f"
    readelf -h "$f" | grep -E "Class: +$class$"
    readelf -h "$f" | grep -E "Machine: +$machine$"
  done
  readelf -d libcore.so | grep -F 'Shared library: [libmeta.so]'
done
