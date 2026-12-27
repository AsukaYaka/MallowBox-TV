#!/usr/bin/env bash
# Run a command on a disposable Android TV Marshmallow ARMv7 AVD.
set -euo pipefail
export PATH="$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"
case "${TV6_IMAGE:-tv}" in
  tv) image='system-images;android-23;android-tv;armeabi-v7a'; engine=qemu2 ;;

  phone) image='system-images;android-23;default;arm64-v8a'; engine=qemu2 ;;
  *) exit 2 ;;
esac
work="${RUNNER_TEMP:-/tmp}/tv6"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export ANDROID_AVD_HOME="$work/avd"
mkdir -p "$ANDROID_AVD_HOME" tv6-results
sudo apt-get update -q -o Acquire::Retries=3 > "$work/apt.log"
sudo apt-get install -y -q --no-install-recommends libpulse0 libxkbcommon-x11-0 libxcb-cursor0 libnss3 libxcomposite1 libasound2t64 >> "$work/apt.log"
sdkmanager --install "$image" 'platform-tools' 'emulator' > "$work/sdkmanager.log" || { tail -c 1200 "$work/sdkmanager.log"; exit 1; }
avdmanager create avd -f -n tv6 -k "$image" -p "$work/tv6.avd" -d tv_720p <<< no
# avdmanager and emulator can use different XDG defaults on Linux.
printf 'avd.ini.encoding=UTF-8\npath=%s/tv6.avd\ntarget=android-23\n' "$work" > "$ANDROID_AVD_HOME/tv6.ini"
grep -E '^(abi.type|image.sysdir|hw.cpu|hw.lcd)' "$work/tv6.avd/config.ini"
# New SDK emulator launchers dropped 32-bit ARM system images.
curl -fLsS --retry 4 https://dl.google.com/android/repository/emulator-linux-5395263.zip -o "$work/emu.zip"
echo "cb3937ff7dbe7c9db48932d0ad6628c766a3b77a810839a902dea423d2b9c614  $work/emu.zip" | sha256sum -c -
unzip -q "$work/emu.zip" -d "$work"
adb start-server
"$work/emulator/emulator" -avd tv6 -engine "$engine" -port 5554 -no-window -no-boot-anim -no-snapshot -no-audio \
  -gpu swiftshader_indirect -memory 1024 -partition-size 1536 -verbose -show-kernel \
  > "$work/emulator.log" 2>&1 &
pid=$!
trap 'kill "$pid" 2>/dev/null || true' EXIT
export ANDROID_SERIAL=emulator-5554
boot=0
ready_pid=
for i in {1..225}; do
  if ! kill -0 "$pid" 2>/dev/null; then tail -n 130 "$work/emulator.log"; exit 1; fi
  # API 23 can show a window before MountService is ready, or restart
  # system_server during first boot. Require two samples from the same process.
  if (( i % 3 == 0 )); then
    current_pid=$(timeout 8 adb shell ps 2>/dev/null | tr -d '\r' | awk '$NF == "system_server" {print $2}' || true)
    if [[ -n "$current_pid" ]] &&
       timeout 10 adb shell service check mount | grep -q 'mount: found' &&
       timeout 10 adb shell pm path android | grep -q '^package:' &&
       timeout 10 adb shell dumpsys window windows | grep -E 'mCurrentFocus=Window' &&
       timeout 12 adb shell settings get global device_provisioned | tr -d '\r' | grep -Eq '^(0|1|null)$'; then
      if [[ "$current_pid" != "$ready_pid" ]]; then
        ready_pid="$current_pid"
        sleep 12
        continue
      fi
      echo "Android package, storage, settings and window services ready (PID $ready_pid)"
      boot=1
      break
    else
      ready_pid=
    fi
  fi
  if (( i % 10 == 0 )); then
    echo "Booting ($i)..."
    tail -n 3 "$work/emulator.log"
    timeout 6 adb logcat -d -t 5 || true
    timeout 8 adb shell getprop | grep -E 'boot[._]|bootanim|init.svc.(surfaceflinger|zygote)' || true
  fi
  sleep 4
done
timeout 15 adb logcat -d > tv6-results/boot-logcat.txt || true
timeout 12 adb shell dumpsys window windows | grep -E 'mFocusedApp|mCurrentFocus' || true
if [ "$boot" != 1 ]; then tail -n 80 "$work/emulator.log"; exit 1; fi
adb shell getprop ro.build.version.release
adb shell date -u
adb shell getprop ro.build.version.sdk | grep -w 23
adb shell getprop ro.product.cpu.abilist | grep -w armeabi-v7a
if [[ "$image" = *android-tv* ]]; then
  # Some API 23 TV images expose the leanback launcher without declaring
  # hardware features; the launcher and APK badging are the real signals.
  adb shell pm list features | grep -E 'television|leanback' || true
fi
adb shell settings put global device_provisioned 1
adb shell settings put secure tv_user_setup_complete 1
adb shell input keyevent KEYCODE_WAKEUP
adb shell wm dismiss-keyguard || true
adb shell settings put secure user_setup_complete 1
for setting in window_animation_scale transition_animation_scale animator_duration_scale; do
  adb shell settings put global "$setting" 0
done
adb shell input keyevent KEYCODE_HOME
adb shell input keyevent 82
adb shell dumpsys window windows | grep -E 'mFocusedApp|mCurrentFocus' || true
adb exec-out screencap -p > tv6-results/boot.png
if [[ "$1" == --prepare-only ]]; then
  # Leave the AVD running across steps on this disposable runner.
  trap - EXIT
  exit 0
fi
"$@"
