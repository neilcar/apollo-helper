#!/usr/bin/env bash
# Build ApolloHelper.app, install it to ~/Applications, and keep it running via a
# LaunchAgent. Safe to re-run (rebuilds and reloads).
set -euo pipefail
HERE="$(cd "$(dirname "$0")" && pwd)"
LABEL="local.apollo-helper"
APP_DIR="$HOME/Applications"
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
LOG="$HOME/Library/Logs/apollo-helper.log"

"$HERE/build.sh"
mkdir -p "$APP_DIR" "$HOME/Library/LaunchAgents" "$HOME/Library/Logs"
rm -rf "$APP_DIR/ApolloHelper.app"
cp -R "$HERE/ApolloHelper.app" "$APP_DIR/"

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
