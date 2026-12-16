# Vaeltrio 2.0.0 · Caelvyr Desktop integration

Planned for 2.0.0. The 1.9 sidebar works independently of Caelvyr Desktop.

## 1. Capture the active Vaeltrio tab from Caelvyr

When the user presses ⇧⌘Space, record the frontmost app before the assistant opens. In Caelvyr’s `ContextCapture.swift`, recognize Vaeltrio (`com.novaos.desktop`). Request the active tab title, URL and selection. Show a removable preview before sending anything to an AI service. Test with a GitHub pull request, a lecture PDF, an empty selection and a tab change during capture.

Evaluate AppleScript or a small `vaeltrio://` and `caelvyr://` handoff. Keep content out of launch URLs. Use a short-lived, single-use reference and verify the receiving app. Respect private browsing and denied permissions. Offer manual paste when a PDF selection is unavailable.

## 2. Send to Caelvyr from Command Center

Use `NSWorkspace.shared.urlForApplication(withBundleIdentifier:)` with `com.novatechnologies.novacopilot`. Register these ⌘K actions through the item provider for `OrbitCommandPaletteController` in `OrbitBrowserTools.swift` when a compatible desktop app is installed.

- **Ask Caelvyr Bubble** opens the floating assistant with the selected passage or a reviewed page excerpt.
- **Create Study Guide in Caelvyr** sends reviewed page text and source information to a study guide draft. Let the user edit the draft and choose DOCX or PDF export and destination.

Test cold launch, an already running assistant, a missing or older companion app, cancellation and large pages.

## 3. Open Repo / Patch

From a selected stack trace or pull request diff, open Caelvyr’s project picker. Confirm the local repository and branch. Route the selected evidence to `ProjectPatch.swift` and its review UI. Show the affected files and proposed diff before the user approves any write. Reject paths outside the chosen repository and recheck changed files before applying. Never execute instructions embedded in a webpage.

Test a clean checkout, overlapping uncommitted edits, a stale diff and cancellation. A cancelled review must leave the project unchanged.
