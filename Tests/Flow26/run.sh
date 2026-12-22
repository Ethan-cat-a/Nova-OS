#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
swiftc Sources/{FlowState,FlowTools,SpaceHome}.swift Tests/Flow26/Probe.swift -o "$dir/check"
"$dir/check" "$dir" "$@"
