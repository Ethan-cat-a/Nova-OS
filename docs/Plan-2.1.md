# Vaeltrio 2.1 · Mac browsing improvements

## Live Split View (development)

Use ⌘\ or the Command Center to place two existing tabs side by side with a draggable divider. Keep each original WebKit view so form text, scroll positions and logins stay in place. Focus controls navigation, context capture and site protection. Keep both visible tabs awake. Close the split without closing either tab. Leave Compare View available as a separate window.

## Temporary views and session management

Watchlist currently polls every 15 minutes with a 25-second timeout. It stops loading, drops the navigation delegate and clears the browser reference. Ghost Tabs stops loading when its popover closes. Cover failed presentation, dismissed previews and repeated checks with lifecycle tests. macOS and WebKit manage the lifetime of shared WebContent processes.

Extract tab layout and lifecycle logic first. Move download state and session persistence into separate modules with tests for cancellation, backup recovery and Space isolation. Preserve existing saved data formats.

## Caelvyr Agent (planned)

Caelvyr 2.15.0 routes the approved page reader and Google search through CSAgentComputerTools. Add a user-selectable Vaeltrio target in the current Caelvyr source. Keep agent access separate from the existing browser-initiated sharing commands.

- Show the exact page or search query and require approval before each action. Limit reads to the active pane of an ordinary HTTP or HTTPS tab. Cancel a pending read when the page, Space or tab changes.
- Share a bounded plain-text excerpt and redacted source address. Exclude form fields and private or internal pages. Treat page content as untrusted input.
- Encode searches as Google queries in a new Vaeltrio tab. Avoid switching to another browser without an explicit choice. Reject requests to run scripts, submit forms or browse arbitrary supplied URLs.

## Passwords and autofill (planned)

Plan a separate opt-in vault using macOS Keychain and LocalAuthentication. Design for signed app upgrades, Touch ID availability and recovery before storing real credentials. Require an explicit user gesture and an exact HTTPS origin match. Never fill credentials in a different frame, submit automatically or include them in assistant context, history, logs or diagnostics.

Offer optional Safari, Chrome and 1Password CSV import with previews, duplicate handling and cancellation. Test synthetic records with quoted commas, multiline fields, empty values and conflicting origins. Require fresh local authentication for export, warn that CSV is plaintext and write only to a user-selected destination with owner-only access.
