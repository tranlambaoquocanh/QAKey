#!/bin/zsh
# Puts ../build/QAKey.app in place of /Applications/QAKey.app: quits the running one, replaces it, opens the new one.
# Stops before touching anything if the new build is not signed like the installed one (the permission would be lost).
set -eo pipefail
NEW="${0:A:h}/../build/QAKey.app"; APP=/Applications/QAKey.app; TMP=${$(mktemp -d):A}; trap 'rm -rf "$TMP"' EXIT
REQ=$(codesign -d -r- "$APP" 2>&1 | sed -n 's/^.*designated => //p'); [[ -n $REQ ]]
codesign --verify --strict -R="$REQ" "$NEW"
cat > "$TMP/quit.swift" <<'S'
import AppKit
let id = "local.qakey.app"
NSRunningApplication.runningApplications(withBundleIdentifier: id).forEach { _ = $0.terminate() }
for _ in 0..<20 where !NSRunningApplication.runningApplications(withBundleIdentifier: id).isEmpty { RunLoop.main.run(until: Date() + 0.25) }
exit(NSRunningApplication.runningApplications(withBundleIdentifier: id).isEmpty ? 0 : 1)
S
swiftc "$TMP/quit.swift" -o "$TMP/quit"; ditto "$NEW" "$TMP/QAKey.app"
"$TMP/quit" || { echo "QAKey is still running; nothing was changed."; exit 1; }
mv "$APP" "$TMP/old.app"; mv "$TMP/QAKey.app" "$APP" || { mv "$TMP/old.app" "$APP"; exit 1; }
codesign --verify --strict "$APP"; open "$APP"
echo "Installed $(plutil -extract CFBundleShortVersionString raw "$APP/Contents/Info.plist")"
