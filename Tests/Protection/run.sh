#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/../.."
temp=$(mktemp -d)
python3 Tests/Protection/fixture.py "$temp/port" >"$temp/log" 2>&1 &
server=$!
trap 'kill "$server" 2>/dev/null || true; rm -rf "$temp"' EXIT
swiftc Sources/ContentBlocker.swift Tests/Protection/Probe.swift -o "$temp/check"
"$temp/check" "$(cat "$temp/port")"
