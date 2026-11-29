#!/usr/bin/env bash
set -euo pipefail

ADB="/c/Users/guill/AppData/Local/Android/Sdk/platform-tools/adb.exe"
if [ ! -x "$ADB" ]; then
  ADB="${LOCALAPPDATA:-}/Android/Sdk/platform-tools/adb.exe"
fi

if "$ADB" devices 2>/dev/null | grep -qE "emulator-[0-9]+\s+device"; then
  echo "Stopping Android emulator..."
  "$ADB" -s emulator-5554 emu kill || true
  echo "Android emulator stopped."
else
  echo "No running Android emulator found."
fi
