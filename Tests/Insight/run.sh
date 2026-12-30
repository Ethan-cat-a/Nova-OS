#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
swift build --disable-sandbox --scratch-path build/SwiftPM
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
cp Sources/*.swift "$dir/"
# Exercise the actual AppKit window with synthetic HTML and scratch storage.
sed -i '' -e '/^@main$/d' -e '/window.makeKeyAndOrderFront(nil)/d' \
 -e '/NSApp.activate(ignoringOtherApps: true)/d' \
 -e '/^    private func persistFlowState() {/,/^    }$/c\
    private func persistFlowState() {}
' -e '/^    private func scheduleSessionSave() {/,/^    }$/c\
    private func scheduleSessionSave() {}
' -e '/^    private func showFlowAlert(_ message: String, detail: String) {/,/^    }$/c\
    private func showFlowAlert(_ message: String, detail: String) { fatalError(message) }
' -e '/ContentBlocker.shared.install(in: configuration)/d' \
 -e 's/file:ResearchCanvas.location(space)/file:URL(fileURLWithPath:CommandLine.arguments[1]).appendingPathComponent(space.uuidString)/' \
 "$dir/NovaOSApp.swift"
cat Tests/Insight/Probe.swift >>"$dir/NovaOSApp.swift"
framework="$PWD/build/SwiftPM/debug"
swiftc -F "$framework" -framework Sparkle -Xlinker -rpath -Xlinker "$framework" "$dir"/*.swift -o "$dir/probe"
"$dir/probe" "$dir"
