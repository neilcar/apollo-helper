# ApolloHelper

Turns the Apollo panel's Hyper+I/O/K/L (from the `apollo_panel` firmware in
pico-keypad) into exact mic on/off and camera on/off through MuteDeck's local REST
API. MuteDeck only has toggle hotkeys, so each push reads MuteDeck's state first and
toggles only when needed. Hotkeys use Carbon `RegisterEventHotKey` (no Accessibility
permission). MuteDeck itself needs Accessibility permission to see Zoom calls.

- `tests/run_tests.sh` runs the decision tests.
- `./install.sh` builds here (ad-hoc signed) and installs the LaunchAgent
  `local.apollo-helper` (log `~/Library/Logs/apollo-helper.log`).
- `./install.sh --release` installs the latest GitHub release instead, signed with
  Developer ID and notarized by `.github/workflows/build.yml`. Tag `v*` to release.
