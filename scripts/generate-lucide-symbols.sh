#!/bin/sh
# Regenerates the Lucide icons of the app: the .symbolset folders in Assets.xcassets/Icons.
# Needs npm (only to download the pinned package to a temporary folder) and Xcode.
# Usage: scripts/generate-lucide-symbols.sh
set -eu

LUCIDE_VERSION="1.89.0"

root="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

cd "$work"
npm pack --silent "lucide-static@$LUCIDE_VERSION" > /dev/null
tar -xzf "lucide-static-$LUCIDE_VERSION.tgz"
swiftc -O "$root/scripts/generate-lucide-symbols.swift" -o generate
./generate package/icons "$root/ios/Sortix/Assets.xcassets/Icons"
