#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
scratch="$(mktemp -d)"
trap 'rm -rf "$scratch"' EXIT
swiftc Sources/{BrowserImport,LoginVault}.swift Tests/Essentials/Probe.swift -o "$scratch/probe"
"$scratch/probe" "$@"
