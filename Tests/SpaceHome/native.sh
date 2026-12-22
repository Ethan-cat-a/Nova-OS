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
  -e '/^        UserDefaults.standard.set(data, forKey: Self.bookmarksDefaultsKey)$/c\
        _ = data
' -e '/^    private func loadTabIfNeeded(_ tab: BrowserTab) {/,/^    }$/s/tab.webView.load(URLRequest(url: url))/_ = url/' \
  -e '/^    private func persistFlowState() {/,/^    }$/c\
    private func persistFlowState() {}
' -e '/^    private func scheduleSessionSave() {/,/^    }$/c\
    private func scheduleSessionSave() {}
' -e '/^                switch action {$/,/^                }$/c\
                DashboardTest.actions.append(action)
' -e '/^        if message.name == "spaceHome" {/i\
        if message.name == "novaNavigate" { DashboardTest.input = message.body as? String; return }
' -e '/^            ghost.quickPeek(url, in: webView)/,/^            }$/c\
            DashboardTest.peeked = url
' -e '/^        if navigationAction.shouldPerformDownload {/i\
        if navigationAction.navigationType == .linkActivated { decisionHandler(.cancel); return }
' -e '/^        ContentBlocker.shared.install(in: configuration)/c\
        configuration.websiteDataStore = .nonPersistent()
' "$dir/NovaOSApp.swift"
cat >> "$dir/NovaOSApp.swift" <<'TEST'

extension AppDelegate {
    func verifyDashboard() async throws {
        continuity.directory = URL(fileURLWithPath: CommandLine.arguments[1])
        continuityEnabled = true
        continuity.activate(flowState.activeSpaceID)
        configureMenu()
        createWindow()
        let originalSize = window.frame
        window.setContentSize(window.minSize)
        window.contentView?.layoutSubtreeIfNeeded()
        precondition(addressField.bounds.width > 120 && !phoneButton.isHiddenOrHasHiddenAncestor)
        print("PASS minimum window toolbar, address width",addressField.bounds.width)
        window.setFrame(originalSize, display:false)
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
        window.contentView?.layoutSubtreeIfNeeded()
        let view = tab.webView
        let center = try await view.evaluateJavaScript("""
            (()=>{const r=document.querySelector('#links a').getBoundingClientRect();return [r.left+r.width/2,r.top+r.height/2]})()
            """) as! [Double]
        let p = NSPoint(x:center[0],y:view.isFlipped ? center[1] : view.bounds.height - center[1])
        let location = view.convert(p, to:nil)
        let hit = window.contentView!.hitTest(location)!
        for kind in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            let event = NSEvent.mouseEvent(with:kind,location:location,modifierFlags:.option,
                timestamp:ProcessInfo.processInfo.systemUptime,windowNumber:window.windowNumber,
                context:nil,eventNumber:1,clickCount:1,pressure:1)!
            if kind == .leftMouseDown { hit.mouseDown(with:event) } else { hit.mouseUp(with:event) }
        }
        for _ in 0..<50 {
            if DashboardTest.peeked != nil { break }
            try await Task.sleep(nanoseconds: 20_000_000)
        }
        precondition(DashboardTest.peeked?.host == "www.google.com" && tab.webView.url?.scheme == "about")
        print("PASS WebKit Option-click intercepted before leaving the source")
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
        let opened = tabs.first { $0.id == tab.id }!
        selectTab(opened)
        let original = opened.webView
        let link = URL(string: "https://reading.example/chapter")!
        openPeekBeside(link,source:original)
        precondition(split.contains(opened.id) && split.contains(selectedTabID!))
        precondition(opened.webView === original && selectedTab?.sessionEntry.value == link.absoluteString)
        snapshotCurrentSpace()
        let previous = flowState.activeSpace!
        precondition(captureCheckpoint(.manual))
        let saved = continuity.checkpoints.first!
        recover(saved, from:previous)
        precondition(flowState.activeSpaceID != previous.id && split.isOpen)
        precondition(selectedTab?.sessionEntry.value == link.absoluteString)
        precondition(flowState.spaces.first(where: { $0.id == previous.id })?.tabs == previous.tabs)
        precondition(continuity.checkpoints.isEmpty)
        switchToSpace(previous.id)
        precondition(continuity.checkpoints.count == 1 && split.isOpen)
        let mark = ReadingMark(address:link.absoluteString,title:"Stars",fraction:0.45,seconds:nil,date:Date())
        continuity.record(mark)
        let existing = selectedTabID!
        let home = createTab()
        precondition(home.homeReading == mark)
        let count = tabs.count
        resumeReading(mark)
        precondition(selectedTabID == existing && tabs.count == count)
        try continuity.clear()
        print("PASS preview promotion, independent checkpoint recovery, original split preserved, resume reuses existing tab")
        let selected = selectedTab!
        let activeID = flowState.activeSpaceID
        let start = Date()
        let due = start.addingTimeInterval(300)
        let closedCount = recentlyClosedTabs.count
        saveScheduledTabs = { _ in false }
        precondition(!scheduleTab(selected, until: due))
        precondition(selectedTab === selected && flowState.activeSpace?.snoozed == nil)
        let store = URL(fileURLWithPath:CommandLine.arguments[1]).appendingPathComponent("snooze.json")
        let suite = UUID().uuidString
        let preferences = UserDefaults(suiteName:suite)!
        defer { preferences.removePersistentDomain(forName:suite) }
        saveScheduledTabs = { FlowStore.save($0, to:preferences, fileURL:store) }
        precondition(scheduleTab(selected, until: due))
        precondition(!tabs.contains(where: { $0.id == existing }) && recentlyClosedTabs.count == closedCount)
        precondition(wakeTimer?.isValid == true)
        precondition(FlowStore.load(from:preferences,fileURL:store)?.activeSpace?.snoozed?.first?.tab.id == existing)
        selectTab(home)
        for _ in 0..<120 {
            if !home.webView.isLoading, (try? await home.webView.evaluateJavaScript("document.getElementById('count')?.textContent")) as? String == "1" { break }
            try await Task.sleep(nanoseconds:25_000_000)
        }
        _ = try await home.webView.evaluateJavaScript("document.getElementById('snoozed').click()")
        for _ in 0..<50 {
            if DashboardTest.actions.last == "snoozed" { break }
            try await Task.sleep(nanoseconds:20_000_000)
        }
        precondition(DashboardTest.actions.last == "snoozed")
        print("PASS dashboard snoozed count and native menu action")
        changeScheduledTab(existing, until: due.addingTimeInterval(60))
        wakeDueTabs(now: due)
        precondition(flowState.activeSpace?.snoozed?.count == 1)
        switchToSpace(next.id)
        let kept = selectedTab
        wakeDueTabs(now:due.addingTimeInterval(61))
        precondition(selectedTab === kept && flowState.activeSpaceID == next.id && wakeTimer == nil)
        switchToSpace(activeID)
        let back = tabs.first(where: { $0.id == existing })!
        precondition(back.loadedView == nil && back.sessionEntry.value == link.absoluteString)
        let visible = selectedTab
        precondition(scheduleTab(back, until: Date().addingTimeInterval(0.8)))
        for _ in 0..<120 {
            if wakeTimer == nil { break }
            try await Task.sleep(nanoseconds:25_000_000)
        }
        precondition(wakeTimer == nil && selectedTab === visible && tabs.contains(where: { $0.id == existing }))
        let returned = tabs.first(where: { $0.id == existing })!
        precondition(scheduleTab(returned, until: due))
        wakeDueTabs(only: existing)
        precondition(selectedTabID == existing && flowState.activeSpace?.snoozed == nil)
        precondition(scheduleTab(selectedTab!, until: due))
        changeScheduledTab(existing, until:nil)
        precondition(flowState.activeSpace?.snoozed == nil && wakeTimer == nil)
        print("PASS failed write leaves tab open, scheduled save, inactive Space, actual timer, focus, wake now and removal")
    }
}
@main @MainActor struct DashboardTest {
    static var peeked: URL?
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
"$dir/probe" "$dir"
