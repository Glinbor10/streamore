#!/usr/bin/env bash
set -euo pipefail

# Override with STREAMORA_ANDROID_EMULATOR if you use a different AVD.
EMU_ID="${STREAMORA_ANDROID_EMULATOR:-streamora_api35}"
BOOT_TIMEOUT_SECONDS="${STREAMORA_BOOT_TIMEOUT:-180}"

resolve_adb() {
  local candidates=(
    "${ANDROID_HOME:-}/platform-tools/adb"
    "${ANDROID_HOME:-}/platform-tools/adb.exe"
    "${ANDROID_SDK_ROOT:-}/platform-tools/adb"
    "${ANDROID_SDK_ROOT:-}/platform-tools/adb.exe"
    "${LOCALAPPDATA:-}/Android/Sdk/platform-tools/adb.exe"
    "$HOME/AppData/Local/Android/Sdk/platform-tools/adb.exe"
    "/c/Users/${USER:-${USERNAME:-}}/AppData/Local/Android/Sdk/platform-tools/adb.exe"
  )
  for c in "${candidates[@]}"; do
    if [ -n "$c" ] && [ -x "$c" ]; then
      printf '%s' "$c"
      return 0
    fi
  done
  if command -v adb >/dev/null 2>&1; then
    command -v adb
    return 0
  fi
  echo "adb not found. Install Android platform-tools or set ANDROID_HOME." >&2
  exit 1
}

ADB="$(resolve_adb)"

# An already connected device (physical or emulator) needs no preparation.
if "$ADB" devices | tr -d '\r' | grep -qE '[[:space:]]device$'; then
  echo "Android device already ready."
  exit 0
fi

echo "Launching Android emulator: $EMU_ID"
flutter emulators --launch "$EMU_ID"

echo "Waiting for adb device..."
"$ADB" wait-for-device

echo "Waiting for Android boot to complete..."
deadline=$((SECONDS + BOOT_TIMEOUT_SECONDS))
until [ "$("$ADB" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r')" = "1" ]; do
  if [ "$SECONDS" -ge "$deadline" ]; then
    echo "Timed out after ${BOOT_TIMEOUT_SECONDS}s waiting for emulator boot." >&2
    exit 1
  fi
  sleep 2
done

echo "Android emulator ready."
