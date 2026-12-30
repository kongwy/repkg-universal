#!/bin/bash
# Unpacks a file made by build.sh and runs the smoke test on the binary inside.
# Usage: test_package.sh Publish/RePKG-<platform>.zip|.tar.gz
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
package=$(cd "$(dirname "$1")" && pwd)/$(basename "$1")
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
cd "$work"

case $package in
    *.zip) unzip -q "$package" ;;
    *.tar.gz) tar -xzf "$package" ;;
esac

binary=$(echo RePKG-*/repkg)
# ls shows the real name; macOS file systems would also accept RePKG here
ls RePKG-* | grep -qx repkg || { echo "The binary is not named repkg"; exit 1; }
for file in repkg LICENSE THIRD-PARTY-NOTICES.txt DOTNET-LICENSE.txt DOTNET-THIRD-PARTY-NOTICES.txt; do
    test -s "$(dirname "$binary")/$file" || { echo "Missing in package: $file"; exit 1; }
done
test -x "$binary" || { echo "repkg is not executable after unpacking"; exit 1; }

if command -v codesign > /dev/null; then
    file "$binary"
    codesign --verify --verbose "$binary"
fi
python3 "$here/smoke_test.py" "$binary"
