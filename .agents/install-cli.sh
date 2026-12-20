#!/bin/bash
set -euo pipefail

tmp=${1:?working directory required}
version=$(sed -nE 's|.*<Version>([^<]+)</Version>.*|\1|p' src/TrelloCli.csproj)
[[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
base="https://github.com/orion-vale-hq/trello-cli/releases/download/v$version"
name=trello-cli-linux-x64
if curl -fsSL --max-time 20 "$base/$name" -o "$tmp/$name" &&
   curl -fsSL --max-time 20 "$base/$name.sha256" -o "$tmp/$name.sha256" &&
   [[ "$(awk 'NR==1 {print $1}' "$tmp/$name.sha256")" == "$(sha256sum "$tmp/$name" | awk '{print $1}')" ]]; then
  binary="$tmp/$name"
else
  dotnet publish src/TrelloCli.csproj -c Release -r linux-x64 --no-self-contained \
    -p:PublishSingleFile=true -o "$tmp/publish" --nologo
  binary="$tmp/publish/TrelloCli"
fi
chmod 755 "$binary"
[[ "$("$binary" --version)" == "trello-cli v$version" ]]
install -m 755 "$binary" "$HOME/.local/bin/trello-cli"
