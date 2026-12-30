#!/bin/bash
# Builds a self-contained RePKG for Apple silicon Macs (no .NET needed to run it).
# Result: Publish/macos/RePKG
set -euo pipefail
cd "$(dirname "$0")/.."

dotnet publish RePKG -c Release -r osx-arm64 --self-contained true \
    -p:PublishSingleFile=true \
    -p:EnableCompressionInSingleFile=true \
    -p:DebugType=none \
    -o Publish/macos

cp LICENSE Publish/macos/
ls -lh Publish/macos
