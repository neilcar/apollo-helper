#!/usr/bin/env bash
# Install ApolloHelper.app to ~/Applications and keep it running via a LaunchAgent.
# Safe to re-run (replaces and reloads).
#   ./install.sh             build here (ad-hoc signed) and install
#   ./install.sh --release   install the latest signed, notarized GitHub release
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
LABEL="local.apollo-helper"
APP_DIR="$HOME/Applications"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
LOG="$HOME/Library/Logs/apollo-helper.log"

if [[ "${1:-}" == "--release" ]]; then
    dl=$(mktemp -d)
    trap 'rm -rf "$dl"' EXIT
    gh release download --repo neilcar/apollo-helper --pattern 'ApolloHelper-*.zip' --dir "$dl"
    ditto -x -k "$dl"/ApolloHelper-*.zip "$dl"
    SRC="$dl/ApolloHelper.app"
    codesign --verify --strict --verbose=1 "$SRC"
    spctl --assess --type execute --verbose=2 "$SRC"   # Developer ID + notarized
else
    "$HERE/build.sh"
    SRC="$HERE/ApolloHelper.app"
fi
mkdir -p "$APP_DIR" "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
rm -rf "$APP_DIR/ApolloHelper.app"
ditto "$SRC" "$APP_DIR/ApolloHelper.app"

cat > "$PLIST" <<PL
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key>
  <array><string>$APP_DIR/ApolloHelper.app/Contents/MacOS/apollo-helper</string></array>
  <key>RunAtLoad</key><true/>
  <key>KeepAlive</key><true/>
  <key>ThrottleInterval</key><integer>10</integer>
  <key>StandardOutPath</key><string>$LOG</string>
  <key>StandardErrorPath</key><string>$LOG</string>
  <key>ProcessType</key><string>Interactive</string>
</dict>
</plist>
PL

launchctl bootout "gui/$(id -u)/$LABEL" 2>/dev/null || true
# bootout returns before the old job is gone; retry until it has.
for _ in 1 2 3 4 5; do
    launchctl bootstrap "gui/$(id -u)" "$PLIST" 2>/dev/null && break
    sleep 1
done
echo "installed $APP_DIR/ApolloHelper.app; LaunchAgent $LABEL; log $LOG"
