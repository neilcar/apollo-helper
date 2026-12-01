#!/usr/bin/env bash
# Build ApolloHelper.app next to this script.
#   ./build.sh                                   ad-hoc signed (local use)
#   SIGN_IDENTITY="Developer ID Application: ..." ./build.sh
#                                                signed for distribution: hardened
#                                                runtime + secure timestamp (CI does this,
#                                                then notarizes; see .github/workflows)
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
APP="$HERE/ApolloHelper.app"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
swiftc -O -warnings-as-errors -o "$APP/Contents/MacOS/apollo-helper" "$HERE/Decision.swift" "$HERE/main.swift"
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleIdentifier</key><string>local.apollo-helper</string>
  <key>CFBundleName</key><string>ApolloHelper</string>
  <key>CFBundleExecutable</key><string>apollo-helper</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleShortVersionString</key><string>1.0</string>
  <key>CFBundleVersion</key><string>1</string>
  <key>LSUIElement</key><true/>
  <key>LSMinimumSystemVersion</key><string>14.0</string>
  <key>NSAppTransportSecurity</key>
  <dict><key>NSAllowsLocalNetworking</key><true/></dict>
</dict>
</plist>
PLIST
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
if [[ "$SIGN_IDENTITY" == "-" ]]; then
    codesign --force --sign - "$APP"
else
    codesign --force --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP"
fi
codesign --verify --strict --verbose=1 "$APP"
echo "built $APP"
