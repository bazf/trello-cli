#!/bin/bash
set -euo pipefail

output=${1:-artifacts}
mkdir -p "$output"
build=$(mktemp -d)
trap 'rm -rf "$build"' EXIT
for arch in arm64 x86_64; do
  rid=osx-arm64
  if [[ "$arch" == x86_64 ]]; then rid=osx-x64; fi
  name=trello-cli-$rid
  dotnet publish src/TrelloCli.csproj -c Release -r "$rid" --self-contained true \
    -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true \
    -p:DebugType=none -p:DebugSymbols=false -p:RestorePackagesWithLockFile=false \
    -p:NuGetLockFilePath="$build/$rid.lock.json" -o "$build/$rid"
  install -m 755 "$build/$rid/TrelloCli" "$output/$name"
  lipo -verify_arch "$arch" "$output/$name"
  codesign --force --sign - "$output/$name"
  codesign --verify --strict "$output/$name"
  if [[ "$(uname -m)" == "$arch" ]]; then
    "$output/$name" --version
    "$output/$name" --delete-card sample --dry-run | grep -q '"dryRun": *true'
  fi
  (
    cd "$output"
    shasum -a 256 "$name" > "$name.sha256"
    shasum -a 256 -c "$name.sha256"
  )
done
