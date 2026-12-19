#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
dir="$(mktemp -d)"
trap 'rm -rf "$dir"' EXIT
swiftc Sources/{FlowState,DesktopBridge,Velocity,Research,ResearchCanvas}.swift Tests/Research/Probe.swift -o "$dir/probe"
"$dir/probe" "$dir"
