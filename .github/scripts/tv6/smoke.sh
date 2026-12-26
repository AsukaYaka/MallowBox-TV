#!/usr/bin/env bash
set -euo pipefail
package=com.appshub.bettbox.tv6
mkdir -p tv6-results
evidence() {
  adb logcat -d > tv6-results/logcat.txt
  grep -E 'FATAL EXCEPTION|UnsatisfiedLinkError|NoSuchMethodError|NoClassDefFoundError|Fatal signal|E/flutter|E flutter|AndroidRuntime.*Exception' tv6-results/logcat.txt | tail -60 || true
  adb exec-out screencap -p > tv6-results/screen.png
}
trap evidence EXIT
adb install -r "$APK" | tee tv6-results/install.txt
grep -q Success tv6-results/install.txt
adb logcat -c
timeout 100 adb shell am start -W -n "$package/com.appshub.bettbox.MainActivity" || true
for i in {1..6}; do
  sleep 10
  adb shell dumpsys window windows | grep -E 'mFocusedApp|mCurrentFocus' || true
  adb shell ps | grep -F "$package" || true
  if adb logcat -d AndroidRuntime:E '*:S' | grep -q 'FATAL EXCEPTION'; then break; fi
done
adb exec-out screencap -p > tv6-results/launch.png
adb shell dumpsys activity activities | grep -E '(ResumedActivity|Resumed:).*com.appshub.bettbox.tv6'
adb shell uiautomator dump /sdcard/tv6.xml
adb pull /sdcard/tv6.xml tv6-results/tree.xml
grep -q 'com.appshub.bettbox.tv6' tv6-results/tree.xml
python3 -u .github/scripts/tv6/subscription.py
