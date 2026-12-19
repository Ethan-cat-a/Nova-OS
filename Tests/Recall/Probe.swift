import AppKit
import WebKit

@main struct Probe {
    @MainActor static func main() async throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        calendar.firstWeekday = 2
        func date(_ day: Int) -> Date {
            calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 2))!
        }
        func match(_ text: String, day: Int, search: Bool = false) -> Bool {
            precondition(Recall.recognizes(text))
            return Recall(text, now: date(18), calendar: calendar).score(
                title: "Black Holes — Café Science", value: "https://example.org/space%20objects",
                search: search, date: date(day)) != nil
        }
        precondition(match("Find that article about black holes I read last Tuesday", day: 15))
        precondition(!match("recall black holes last Tuesday", day: 16))
        precondition(match("recall cafe yesterday", day: 17))
        precondition(match("recall space objects today", day: 18))
        precondition(!match("recall space objects today", day: 17))
        precondition(match("what did I search for yesterday", day: 17, search: true))
        precondition(!match("recall searches yesterday", day: 17))
        precondition(match("recall pages last week", day: 13))
        precondition(!match("recall pages last week", day: 14))
        precondition(!match("recall red giants", day: 15))
        precondition(!Recall.recognizes("search the web"))
        print("PASS Recall date boundaries, natural phrases, type filters, keywords and misses")

        let suite = "VaeltrioProbe." + UUID().uuidString
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let left = FlowTabState(kind:"website",value:"https://one.example")
        let right = FlowTabState(kind:"search",value:"space",pinned:true)
        let space = FlowSpaceState(name:"Research",tabs:[right,left],selectedTabID:right.id)
        var state = FlowState(schemaVersion:1,activeSpaceID:space.id,spaces:[space,FlowSpaceState(name:"Other")])
        let legacy = try JSONEncoder().encode(state)
        precondition(!String(decoding: legacy, as: UTF8.self).contains("\"split\""))
        defaults.set(legacy,forKey:FlowStore.key)
        precondition(FlowStore.load(from:defaults) == state)
        let pair = FlowSplit(left:left.id,right:right.id,fraction:0.32)
        state.spaces[0].split = pair
        precondition(FlowStore.save(state,to:defaults))
        precondition(FlowStore.load(from:defaults) == state)
        state.spaces[0].split = FlowSplit(left:left.id,right:right.id,fraction:1.2)
        precondition(state.normalized().activeSpace?.split == nil)
        state.spaces[0].split = pair
        state.spaces[0].tabs.removeLast()
        precondition(state.normalized().activeSpace?.split == nil)
        print("PASS legacy migration, pane order, active tab, Space isolation, invalid divider and removed tab")

        let web = WKWebView(frame:NSRect(x:0,y:0,width:800,height:500))
        web.loadHTMLString("""
        <article>Public notes<input value="private"><textarea>draft</textarea>
        <div contenteditable>editing</div><div hidden>hidden</div><div role="textbox">secret</div>
        <b>Visible</b></article><aside>Selected passage</aside>
        """, baseURL:URL(string:"https://example.org"))
        for _ in 0..<100 {
            try await Task.sleep(nanoseconds: 30_000_000)
            if !web.isLoading { break }
        }
        func check(_ action: DesktopAction, _ expected: String) async throws {
            let value = try await web.evaluateJavaScript(action.script, in: nil, contentWorld: .defaultClient)
            precondition(value as? String == expected)
        }
        try await check(.ask,"Public notes Visible")
        try await check(.patch,"")
        for selector in ["article","aside","[contenteditable]"] {
            _ = try await web.evaluateJavaScript("getSelection().selectAllChildren(document.querySelector('\(selector)'));true")
            try await check(.ask,selector == "aside" ? "Selected passage" : "")
            try await check(.study,"Public notes Visible")
        }
        print("PASS WebKit article, selection and editable content exclusions")
    }
}
