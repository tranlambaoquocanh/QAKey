#!/bin/zsh
# Builds QAKey.app for Apple Silicon with the Command Line Tools only (no Xcode).
#   ./build-qakey.sh            -> ../build/QAKey.app
#   ./build-qakey.sh --screens  -> ../Design/giao-dien.html, photographs of the app's real windows. Leaves the app alone.
set -e
ROOT=${0:A:h}; SRC="$ROOT/Sources/OpenKey/macOS/ModernKey"; MIN=14.0
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT #leave nothing behind
ID=local.qakey.app; APP="$TMP/QAKey.app"; DEFS=(); SWIFTDEFS=()
cd "$SRC"; SWIFT=(UI/*.swift)
if [[ $1 == --screens ]]; then
  ID=local.qakey.screens; DEFS=(-DEXPORT_UI); SWIFTDEFS=(-DEXPORT_UI -Xcc -DEXPORT_UI); SWIFT+=("$ROOT/Tools/export-ui.swift")
fi
JOBS=(); mkdir -p "$TMP/obj" "$APP/Contents/MacOS" "$APP/Contents/Resources"

swiftc -parse-as-library -wmo -O -swift-version 5 -module-name QAKey -target arm64-apple-macosx$MIN $SWIFTDEFS \
  -import-objc-header UI/QABridge.h -emit-objc-header-path "$TMP/QAKey-Swift.h" \
  -emit-module -emit-module-path "$TMP/QAKey.swiftmodule" -c $SWIFT -o "$TMP/obj/swift.o"
for f in *.m *.mm UI/*.mm ../../engine/*.cpp; do
  flags=(-arch arm64 -mmacosx-version-min=$MIN -Os -DNDEBUG $DEFS -Wno-deprecated-declarations -I. -I../../engine -I"$TMP")
  [[ $f == *.m ]] || flags+=(-std=gnu++14)
  [[ $f == *.cpp ]] || flags+=(-fobjc-arc -fobjc-weak)
  clang $flags -c "$f" -o "$TMP/obj/${f:t}.o" & JOBS+=($!)
done
for job in $JOBS; do wait $job; done #stops here if one of them failed
swiftc -target arm64-apple-macosx$MIN "$TMP"/obj/*.o -o "$APP/Contents/MacOS/QAKey" -lc++ \
  -framework Cocoa -framework Carbon -framework ServiceManagement -framework SwiftUI

cp Resources/QAKey.icns "$APP/Contents/Resources/Icon.icns"
cp "$ROOT/LICENSE" "$ROOT/NOTICE-QAKey.md" "$APP/Contents/Resources/"
sed -e 's/$(DEVELOPMENT_LANGUAGE)/vi/;s/$(EXECUTABLE_NAME)/QAKey/;s/$(PRODUCT_NAME)/QAKey/' -e "s/\$(PRODUCT_BUNDLE_IDENTIFIER)/$ID/" \
    -e "s/\$(MARKETING_VERSION)/1.1.9/;s/\$(CURRENT_PROJECT_VERSION)/12/;s/\$(MACOSX_DEPLOYMENT_TARGET)/$MIN/;s/\$(BUILD_DATE)/$(date +%d.%m.%Y)/" Info.plist > "$APP/Contents/Info.plist"
plutil -lint -s "$APP/Contents/Info.plist"
# Signed with this Mac's own certificate, so macOS keeps the Accessibility permission from one build to the next.
IDENTITY=-
if [[ $1 != --screens ]]; then
  IDENTITY=${SIGN_IDENTITY:-$(security find-identity -p codesigning | awk '/"QAKey Signing"/ {print $2; exit}')}
  [[ -n $IDENTITY ]] || { IDENTITY=-; echo "No \"QAKey Signing\" certificate: the permission must be given again after this build."; }
fi
codesign --force --sign "$IDENTITY" "$APP"; codesign --verify --strict "$APP"

if [[ $1 == --screens ]]; then
  mkdir -p "$ROOT/../Design"
  "$APP/Contents/MacOS/QAKey" "$ROOT/Tools/giao-dien.template.html" "$ROOT/../Design/giao-dien.html" ${2:+"$2"}
  defaults delete $ID >/dev/null 2>&1 || true
  echo "Wrote ${ROOT:h}/Design/giao-dien.html"
else
  OUT="$ROOT/../build"; mkdir -p "$OUT"; rm -rf "$OUT/QAKey.app"; mv "$APP" "$OUT/"; echo "Built ${ROOT:h}/build/QAKey.app"
fi
