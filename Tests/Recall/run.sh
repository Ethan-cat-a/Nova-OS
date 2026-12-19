#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
dir="$(mktemp -d)"
trap 'rm -rf "$dir"' EXIT
swiftc Sources/{Recall,FlowState,DesktopBridge}.swift Tests/Recall/Probe.swift -o "$dir/recall"
"$dir/recall"
swiftc Sources/LiveSplit.swift Tests/LiveSplit/Probe.swift -o "$dir/split"
"$dir/split"
