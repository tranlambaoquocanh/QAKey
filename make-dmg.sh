#!/bin/zsh
# Packs ../build/QAKey.app into ../build/QAKey-<version>.dmg, with the guide and the full source code (GPL-3.0).
set -eo pipefail
ROOT=${0:A:h}; APP="$ROOT/../build/QAKey.app"
codesign --verify --strict "$APP"
VERSION=$(plutil -extract CFBundleShortVersionString raw "$APP/Contents/Info.plist"); OUT="$ROOT/../build/QAKey-$VERSION.dmg"
TMP=${$(mktemp -d):A}; MNT="$TMP/mnt"; trap '[[ -d "$MNT/QAKey.app" ]] && hdiutil detach -quiet "$MNT"; rm -rf "$TMP"' EXIT

mkdir -p "$TMP/disk" "$TMP/QAKey-$VERSION" "$MNT"
ditto "$APP" "$TMP/disk/QAKey.app"
ln -s /Applications "$TMP/disk/Applications"
cp "$ROOT/Tools/huong-dan-cai.txt" "$TMP/disk/Hướng dẫn cài.txt"
xattr -w com.apple.TextEncoding "utf-8;134217984" "$TMP/disk/Hướng dẫn cài.txt"
cp "$APP/Contents/Resources/Icon.icns" "$TMP/disk/.VolumeIcon.icns"

# every source file that is not ignored by git, without the history or Xcode's per-user files
cd "$ROOT"
git ls-files -co --exclude-standard -z | while IFS= read -r -d '' f; do
  if [[ -f $f && $f != *xcuserdata* && $f != *.DS_Store ]]; then printf '%s\n' "$f"; fi
done > "$TMP/files"
cpio -pdm --quiet "$TMP/QAKey-$VERSION" < "$TMP/files"
[[ $(find "$TMP/QAKey-$VERSION" -type f | wc -l) -eq $(wc -l < "$TMP/files") ]] # all of them
ditto -c -k --norsrc --keepParent "$TMP/QAKey-$VERSION" "$TMP/disk/Mã nguồn QAKey.zip"

hdiutil create -quiet -srcfolder "$TMP/disk" -volname "QAKey" -fs HFS+ -format UDRW "$TMP/rw.dmg"
hdiutil attach -quiet -nobrowse -noautoopen -mountpoint "$MNT" "$TMP/rw.dmg"
SetFile -a C "$MNT" # show the volume icon
hdiutil detach -quiet "$MNT"
rm -f "$OUT"; hdiutil convert -quiet "$TMP/rw.dmg" -format UDZO -imagekey zlib-level=9 -o "$OUT"
echo "Built ${OUT:A}"
