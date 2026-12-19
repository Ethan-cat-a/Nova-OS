#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
# Compile a temporary copy with an offscreen entry point. Skip app startup,
# Sparkle, real session loading, and window activation.
swift build --disable-sandbox --scratch-path build/SwiftPM
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
cp Sources/*.swift "$dir/"
sed -i '' -e '/^@main$/d' -e '/^        window.makeKeyAndOrderFront(nil)$/d' -e '/^        NSApp.activate(ignoringOtherApps: true)$/d' "$dir/NovaOSApp.swift"
cat >> "$dir/NovaOSApp.swift" <<'TEST'

extension AppDelegate {
    func verifyFocus() {
        configureMenu()
        createWindow()
        let host = window.contentView!
        let left = WKWebView(frame:host.bounds)
        let right = WKWebView(frame:host.bounds)
        for mode in [0,1,2] {
            layoutMode = mode
            applyLayout()
            host.layoutSubtreeIfNeeded()
            let before = contentHost.frame
            let id = UUID()
            split.show(in:contentHost,left:(id,left),right:(UUID(),right)) { _ in }
            toggleFocusMode()
            host.layoutSubtreeIfNeeded()
            precondition(strip.isHidden && contentHost.frame.width == host.frame.width && !addressField.isHiddenOrHasHiddenAncestor)
            precondition(split.contains(id) && focusHidden.allSatisfy { $0.isHidden })
            toggleFocusMode()
            host.layoutSubtreeIfNeeded()
            precondition(!strip.isHidden && contentHost.frame == before && split.contains(id))
            split.close()
            print("PASS Focus Mode toggle, address visible, split intact, layout restored",mode)
        }
    }
}
@main @MainActor struct FocusTest {
    static func main() {
        NSApplication.shared.setActivationPolicy(.prohibited)
        AppDelegate().verifyFocus()
    }
}
TEST
framework="$PWD/build/SwiftPM/debug"
swiftc -F "$framework" -framework Sparkle -Xlinker -rpath -Xlinker "$framework" "$dir"/*.swift -o "$dir/probe"
"$dir/probe"
