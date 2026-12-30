#!/bin/bash
# Builds a self-contained RePKG (no .NET needed to run it) and packs it.
# Usage: build.sh osx-arm64|osx-x64|linux-x64
# Result: Publish/RePKG-<platform>/ and beside it a .zip (macOS) or .tar.gz (Linux)
set -euo pipefail
cd "$(dirname "$0")/.."

rid=${1:?usage: build.sh osx-arm64|osx-x64|linux-x64}
name=RePKG-${rid/osx/macos}
options=()
if [[ $rid == linux-* ]]; then
    # Otherwise .NET refuses to start on systems without the ICU library
    options+=(-p:InvariantGlobalization=true)
fi

rm -rf "Publish/$name" "Publish/$name.zip" "Publish/$name.tar.gz"
dotnet publish RePKG -c Release -r "$rid" --self-contained true \
    -p:PublishSingleFile=true \
    -p:EnableCompressionInSingleFile=true \
    -p:DebugType=none \
    ${options[@]+"${options[@]}"} \
    -o "Publish/$name"

# Commands are lowercase on macOS and Linux
mv "Publish/$name/RePKG" "Publish/$name/repkg"

# Licences of RePKG and of the .NET runtime inside the binary.
# publish already copies RePKG's own THIRD-PARTY-NOTICES.txt.
cp LICENSE "Publish/$name/"
packages=${NUGET_PACKAGES:-$HOME/.nuget/packages}
runtime=$(ls -d "$packages/microsoft.netcore.app.runtime.$rid"/* | sort -V | tail -1)
cp "$runtime/LICENSE.TXT" "Publish/$name/DOTNET-LICENSE.txt"
cp "$runtime/THIRD-PARTY-NOTICES.TXT" "Publish/$name/DOTNET-THIRD-PARTY-NOTICES.txt"

cd Publish
if [[ $rid == osx-* ]]; then
    zip -r -X "$name.zip" "$name"
else
    tar -czf "$name.tar.gz" "$name"
fi
ls -l "$name" "$name".*
