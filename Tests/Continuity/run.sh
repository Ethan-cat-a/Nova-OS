#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
swiftc Sources/{FlowState,Continuity,ReadingTracker,Discovery,ContentBlocker,SpaceHome,CheckpointPicker}.swift Tests/Continuity/Probe.swift -o "$dir/probe"
"$dir/probe" "$dir" "$@"
