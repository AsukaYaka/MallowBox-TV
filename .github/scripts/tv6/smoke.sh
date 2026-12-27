#!/usr/bin/env bash
set -euo pipefail
package=io.github.asukayaka.mallowbox.tv
mkdir -p tv6-results
evidence() {
  adb logcat -d > tv6-results/logcat.txt
  grep -E 'FATAL EXCEPTION|UnsatisfiedLinkError|NoSuchMethodError|NoClassDefFoundError|Fatal signal|E/flutter|E flutter|AndroidRuntime.*Exception' tv6-results/logcat.txt | tail -60 || true
  adb exec-out screencap -p > tv6-results/screen.png
}
trap evidence EXIT
initial="$APK"
if [[ "${TV6_TEST:-}" == upgrade ]]; then initial=baseline.apk; fi
adb install -r "$initial" | tee tv6-results/install.txt
grep -q Success tv6-results/install.txt
adb logcat -c
timeout 100 adb shell am start -W -n "$package/com.appshub.bettbox.MainActivity" || true
for i in {1..6}; do
  sleep 10
  if adb logcat -d AndroidRuntime:E '*:S' | grep -q 'FATAL EXCEPTION'; then exit 1; fi
  if adb shell dumpsys window windows | grep -E "mCurrentFocus=.*$package" &&
     adb shell ps | grep -F "$package" &&
     adb shell uiautomator dump /sdcard/tv6.xml &&
     adb pull /sdcard/tv6.xml tv6-results/tree.xml &&
     grep -Fq "$package" tv6-results/tree.xml; then break; fi
done
adb exec-out screencap -p > tv6-results/launch.png
adb shell dumpsys activity activities | grep -E "(ResumedActivity|Resumed:).*$package"
grep -Fq "$package" tv6-results/tree.xml
python3 -u .github/scripts/tv6/subscription.py
