#!/usr/bin/env bash
# Build and run the ApolloHelper decision tests (no Xcode project needed).
set -euo pipefail
cd "$(dirname "$0")"
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
# main.swift is the test entry point; Decision.swift is compiled in alongside.
cp DecisionTests.swift "$out/main.swift"
swiftc -O -warnings-as-errors ../Decision.swift "$out/main.swift" -o "$out/tests"
"$out/tests"
