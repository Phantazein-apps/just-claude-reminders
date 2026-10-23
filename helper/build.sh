#!/bin/bash
# Builds bin/reminders-helper as a universal (arm64 + x86_64) binary.
set -euo pipefail
cd "$(dirname "$0")/.."

SWIFTC=(swiftc)
# swiftc fails when invoked from a Rosetta (x86_64) shell on Apple silicon.
if [ "$(sysctl -n hw.optional.arm64 2>/dev/null || echo 0)" = "1" ]; then
  SWIFTC=(/usr/bin/arch -arm64 /usr/bin/swiftc)
fi

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
mkdir -p bin

for ARCH in arm64 x86_64; do
  "${SWIFTC[@]}" -O -target "$ARCH-apple-macos13" \
    -Xlinker -sectcreate -Xlinker __TEXT -Xlinker __info_plist -Xlinker helper/Info.plist \
    helper/main.swift -o "$TMP/helper-$ARCH"
done

lipo -create "$TMP/helper-arm64" "$TMP/helper-x86_64" -output bin/reminders-helper
codesign --force --sign - --identifier com.phantazein.just-claude-reminders.helper bin/reminders-helper
echo "Built bin/reminders-helper"
