#!/usr/bin/env bash
# usage: tools/build.sh <windows-x64|linux-x64|macos-universal> <output dir>
set -euo pipefail

love=11.5
target=$1
root=$(cd "$(dirname "$0")/.." && pwd)
mkdir -p "$2"
out=$(cd "$2" && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

(cd "$root/src" && zip -qr "$work/game.love" .)
cd "$work"

fetch() {
    curl -fsSL --retry 3 -o "$1" "https://github.com/love2d/love/releases/download/$love/$1"
}

case $target in
windows-x64)
    fetch "love-$love-win64.zip"
    unzip -q "love-$love-win64.zip"
    cat "love-$love-win64/love.exe" game.love > "$out/MicroWorld.exe"
    cp "love-$love-win64/"*.dll "love-$love-win64/license.txt" "$out/"
    ;;
linux-x64)
    fetch "love-$love-x86_64.AppImage"
    chmod +x "love-$love-x86_64.AppImage"
    "./love-$love-x86_64.AppImage" --appimage-extract > /dev/null
    cp game.love squashfs-root/MicroWorld.love
    # the launcher of the AppImage has a line meant for exactly this
    sed -i 's|^#FUSE_PATH="$APPDIR/my_game.love"|FUSE_PATH="$APPDIR/MicroWorld.love"|' squashfs-root/AppRun
    grep -q '^FUSE_PATH=' squashfs-root/AppRun
    mv squashfs-root/AppRun squashfs-root/MicroWorld
    cp -R squashfs-root/. "$out/"
    ;;
macos-universal)
    fetch "love-$love-macos.zip"
    unzip -q "love-$love-macos.zip"
    mv love.app MicroWorld.app
    cp game.love MicroWorld.app/Contents/Resources/
    # without its own identifier and file types the game would pose as LÖVE itself
    python3 - MicroWorld.app/Contents/Info.plist <<'PY'
import plistlib, sys

with open(sys.argv[1], "rb") as file:
    info = plistlib.load(file)
info["CFBundleName"] = "MicroWorld"
info["CFBundleIdentifier"] = "com.github.nikitaberezhnyj.microworld"
del info["UTExportedTypeDeclarations"]
info.pop("CFBundleDocumentTypes", None)
with open(sys.argv[1], "wb") as file:
    plistlib.dump(info, file)
PY
    # -y keeps the symlinks inside the frameworks
    zip -qry "$out/MicroWorld.zip" MicroWorld.app
    ;;
*)
    echo "unknown target: $target" >&2
    exit 1
    ;;
esac
