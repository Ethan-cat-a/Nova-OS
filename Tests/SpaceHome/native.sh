#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
swift build --disable-sandbox --scratch-path build/SwiftPM
dir=$(mktemp -d)
trap 'rm -rf "$dir"' EXIT
cp Sources/*.swift "$dir/"
# Exercise the real tab and message paths offscreen. Suppress disk writes and
# substitute a recorder for each dashboard action that would pop up native UI.
sed -i '' -e '/^@main$/d' -e '/^        window.makeKeyAndOrderFront(nil)$/d' \
  -e '/^        NSApp.activate(ignoringOtherApps: true)$/d' \
  -e '/^        UserDefaults.standard.set(data, forKey: Self.bookmarksDefaultsKey)$/d' \
  -e '/^    private func persistFlowState() {/,/^    }$/c\
    private func persistFlowState() {}
' -e '/^    private func scheduleSessionSave() {/,/^    }$/c\
    private func scheduleSessionSave() {}
' -e '/^                switch action {$/,/^                }$/c\
                DashboardTest.actions.append(action)
' -e '/^        if message.name == "spaceHome" {/i\
        if message.name == "novaNavigate" { DashboardTest.input = message.body as? String; return }
' -e '/^        ContentBlocker.shared.install(in: configuration)/c\
        configuration.websiteDataStore = .nonPersistent()
' "$dir/NovaOSApp.swift"
cat >> "$dir/NovaOSApp.swift" <<'TEST'

extension AppDelegate {
    func verifyDashboard() async throws {
        configureMenu()
        createWindow()
        let first = flowState.activeSpaceID
        let next = FlowSpaceState(name: "Study")
        flowState.spaces.append(next)
        let tab = createTab()
        let other = createTab(select: false, loadImmediately: false)
        applyStyle(.init(scene: 2, accent: 3, layout: 1))
        precondition(layoutMode == 1 && other.loadedView == nil)
        for _ in 0..<150 {
            try await Task.sleep(nanoseconds: 25_000_000)
            if !tab.webView.isLoading && tab.webView.title != nil { break }
        }
        _ = try await tab.webView.evaluateJavaScript("""
            window.webkit.messageHandlers.spaceHome.postMessage({ticket:"invalid",action:"invalid"});
            document.querySelectorAll('[data-action]').forEach(button=>button.click());
            document.getElementById('query').value='  hello  ';
            document.getElementById('search').requestSubmit();
            """)
        for _ in 0..<50 {
            try await Task.sleep(nanoseconds: 20_000_000)
            if DashboardTest.actions.count == 4 && DashboardTest.input != nil { break }
        }
        print("Actions", DashboardTest.actions, "query", DashboardTest.input ?? "missing")
        precondition(DashboardTest.actions == ["spaces", "canvas", "recall", "customize"])
        precondition(DashboardTest.input == "hello")
        let oldTicket = tab.homeTicket
        applyStyle(.init(scene: 2, accent: 4, layout: 1))
        for _ in 0..<150 {
            try await Task.sleep(nanoseconds: 25_000_000)
            if tab.homeTicket != oldTicket && !tab.webView.isLoading { break }
        }
        let draft = try await tab.webView.evaluateJavaScript("document.getElementById('query').value") as? String
        precondition(tab.homeTicket != oldTicket && draft == "  hello  ")
        print("PASS preserved search draft during customization")
        beginSplit(tab, other)
        selectTab(tab)
        switchToSpace(next.id)
        applyStyle(.init(scene: 1, accent: 1, layout: 2))
        switchToSpace(first)
        precondition(layoutMode == 1 && currentStyle.scene == 2 && currentStyle.accent == 4)
        precondition(split.isOpen && split.contains(tab.id) && selectedTabID == tab.id)
        cycleLayout()
        cycleLayout()
        precondition(layoutMode == 0)
        switchToSpace(next.id)
        precondition(currentStyle.scene == 1 && layoutMode == 2)
        switchToSpace(first)
        precondition(layoutMode == 0)
        print("PASS native actions, input trimming, ticket validation, split restoration, per-Space layout")
        let website = createTab(entry: SessionEntry(kind: .website, value: "https://example.com/article"),
                                select: false, loadImmediately: false)
        selectedTabID = website.id
        toggleShortcut()
        precondition(bookmarks.count == 1 && currentStyle.shortcuts == [bookmarks[0].id])
        toggleShortcut()
        precondition(bookmarks.count == 1 && currentStyle.shortcuts.isEmpty)
        toggleShortcut()
        toggleCurrentBookmark()
        precondition(bookmarks.isEmpty && currentStyle.shortcuts.isEmpty)
        print("PASS pin, unpin, bookmark retention and cleanup")
        bookmarks = (0..<5000).map { Bookmark(id: UUID(), title: "Example \($0)", url: "https://test.example/\($0)") }
        bookmarks.append(Bookmark(id: UUID(), title: "Example", url: "https://test.example/0"))
        let rows = addressSuggestions(for: "example")
        let ranked = rows.filter { $0.icon == "star.fill" }
        precondition(rows.count == 7 && ranked.first?.title == "Example" && ranked[1].title == "Example 1")
        precondition(Set(rows.map(\.detail)).count == 7)
        precondition(addressSuggestions(for: "").last?.detail == "https://test.example/6")
        print("PASS bounded results, stable ties, deduplication, late exact match in 5,001 bookmarks")
    }
}
@main @MainActor struct DashboardTest {
    static var actions: [String] = []
    static var input: String?
    static func main() async throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        try await AppDelegate().verifyDashboard()
    }
}
TEST
framework="$PWD/build/SwiftPM/debug"
swiftc -F "$framework" -framework Sparkle -Xlinker -rpath -Xlinker "$framework" "$dir"/*.swift -o "$dir/probe"
"$dir/probe"
