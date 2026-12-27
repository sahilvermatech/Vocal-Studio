#!/bin/zsh
set -e
cd "$(dirname "$0")"
export CLANG_MODULE_CACHE_PATH="$PWD/../work/cache"
mkdir -p "$CLANG_MODULE_CACHE_PATH"
dest="${DESTINATION:-../outputs}"
mkdir -p "$dest"
stage=$(mktemp -d)
app="$stage/Vocal Studio.app"
mkdir -p "$app/Contents/"{MacOS,Resources}
cp Info.plist "$app/Contents/"
cp -R UI "$app/Contents/Resources/"
cp Vocal.icns "$app/Contents/Resources/"
swiftc -O -target arm64-apple-macosx14.4 -suppress-warnings *.swift -o "$app/Contents/MacOS/VocalStudio"

codesign --force -s - --identifier local.sahil.VocalStudio "$app"
codesign --verify --deep --strict "$app"
ditto --norsrc "$app" "$dest/Vocal Studio.app"
ditto -c -k --norsrc --keepParent "$app" "$dest/Vocal-Studio.zip"
echo "Built $dest/Vocal Studio.app"
