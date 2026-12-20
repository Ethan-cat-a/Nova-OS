#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
dir="$(mktemp -d)"
trap 'rm -rf "$dir"' EXIT
swiftc Sources/{FlowState,SpaceHome}.swift Tests/SpaceHome/Probe.swift -o "$dir/check"
"$dir/check" "$dir" "$@"
