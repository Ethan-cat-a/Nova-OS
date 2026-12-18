#!/bin/bash
set -euo pipefail
peer="$(cd "${1:?Pass the Caelvyr repository path}/Caelvyr/Sources" && pwd)"
cd "$(dirname "$0")/../.."
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
app="$temp/BridgeProbe.app"
mkdir -p "$app/Contents/MacOS"
cat > "$app/Contents/Info.plist" <<PLIST
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>com.novaos.test.$(uuidgen)</string>
<key>CFBundleExecutable</key><string>Probe</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>LSUIElement</key><true/>
</dict></plist>
PLIST
echo '<plist version="1.0"><dict><key>com.apple.security.app-sandbox</key><true/></dict></plist>' > "$temp/entitlements.plist"
swiftc "$peer/WordDocument.swift" "$peer/ContextCapture.swift" Tests/DesktopBridge/Receiver.swift -o "$app/Contents/MacOS/Probe"
codesign --force --sign - --entitlements "$temp/entitlements.plist" "$app"
swiftc Sources/DesktopBridge.swift Tests/DesktopBridge/Sender.swift -o "$temp/send"
"$temp/send" "$app"
swiftc "$peer/ProjectPatch.swift" "$peer/WordDocument.swift" Tests/DesktopBridge/Workflows.swift -o "$temp/workflows"
"$temp/workflows"
