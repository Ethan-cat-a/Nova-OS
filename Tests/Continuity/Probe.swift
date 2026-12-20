import WebKit

@MainActor
final class Receiver: NSObject, WKScriptMessageHandler {
    var events = [[String: Any]]()
    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        guard message.frameInfo.isMainFrame, message.name == ReadingTracker.handler,
              let body = message.body as? [String: Any] else { return }
        events.append(body)
    }
}

@main @MainActor struct Probe {
    static let address = "https://article.example/chapter"
    static let url = URL(string:address)!
    static func main() async throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        let dir = URL(fileURLWithPath:CommandLine.arguments[1])
        let article = FlowTabState(kind:"website", value:address, title:"How stars form", pinned:true)
        let left = FlowTabState(kind:"website",value:"https://sample.org/",group:"Science")
        let right = FlowTabState(kind:"search",value:"planets",group:"Science")
        let secret = FlowTabState(kind:"website",value:"https://person:secret@sample.org/")
        var space = FlowSpaceState(name:"Science",tabs:[article,left,right,secret], selectedTabID:right.id)
        space.split = FlowSplit(left:left.id,right:right.id,fraction:0.4)
        let store = ContinuityStore()
        store.directory = dir
        store.activate(space.id)
        precondition(store.capture(space, layout:2, trigger:.automatic))
        precondition(!store.capture(space, layout:2, trigger:.automatic))
        precondition(store.capture(space, layout:2, trigger:.manual))
        precondition(store.checkpoints.count == 1)
        let checkpoint = store.checkpoints[0]
        let copy = checkpoint.recovered(name:"Science",appearance:SpaceAppearance(scene:4))
        precondition(copy.id != space.id && copy.tabs.count == 3 && copy.tabs[0].pinned)
        precondition(copy.appearance?.layout == 2 && copy.appearance?.scene == 0)
        precondition(copy.tabs[1].group == "Science" && copy.tabs[2].group == "Science")
        precondition(copy.selectedTabID == copy.tabs[2].id && copy.split?.fraction == 0.4)
        precondition(copy.split?.left == copy.tabs[1].id && copy.split?.right == copy.tabs[2].id)
        precondition(Set(copy.tabs.map(\.id)).isDisjoint(with:Set(space.tabs.map(\.id))))
        precondition(space.tabs.count == 4 && space.selectedTabID == right.id)
        print("PASS original untouched, fresh IDs, pins, groups, active pane, divider and layout")
        space.tabs[1].title = "New page"
        precondition(!store.capture(space, layout:2, trigger:.automatic))
        precondition(store.capture(space, layout:2, trigger:.close))
        space.tabs[1].title = "Another page"
        precondition(!store.capture(space, layout:2, trigger:.close))
        for i in 0...22 {
            space.tabs[1].title = "Tab \(i)"
            precondition(store.capture(space,layout:0,trigger:.manual))
        }
        precondition(store.checkpoints.count == 20)
        let picker = CheckpointPicker(store.checkpoints)
        let panel = picker.makePanel()
        let menu = panel.subviews.compactMap { $0 as? NSPopUpButton }.first!
        let list = panel.subviews.compactMap { $0 as? NSScrollView }.first!.documentView as! NSTextView
        precondition(menu.numberOfItems == 20 && list.string.contains("Tab 22"))
        menu.selectItem(at:1)
        precondition(menu.sendAction(menu.action!, to:menu.target))
        precondition(list.string.contains("Tab 21") && !list.string.contains("Tab 22"))
        print("PASS native checkpoint selection updates tab preview")
        let mark = ReadingMark(address:address,title:"Stars",fraction:0.43,seconds:nil,date:Date())
        store.record(mark)
        store.record(ReadingMark(address:"https://sample.org/?access_token=abc",title:"Private",fraction:0.55,seconds:nil,date:Date()))
        precondition(store.latest == mark)
        let next = UUID()
        store.activate(next)
        precondition(store.latest == nil && store.checkpoints.isEmpty)
        let another = ContinuityStore()
        another.directory = dir
        another.activate(space.id)
        precondition(another.latest == mark && another.checkpoints.count == 20)
        another.record(ReadingMark(address:address,title:"Finished",fraction:0.99,seconds:nil,date:Date()))
        precondition(another.latest == nil)
        let video = ReadingMark(address:"https://www.youtube.com/watch?v=test",title:"Topic",fraction:0.5,seconds:79,date:Date())
        precondition(video.valid && video.detail.contains("1:19"))
        another.record(video)
        precondition(another.flush())
        try another.clear(space:space.id)
        precondition(another.checkpoints.isEmpty && another.latest == nil)
        let expired = Date().addingTimeInterval(-15*86400)
        another.record(ReadingMark(address:address,title:"Old",fraction:0.3,seconds:nil,date:expired))
        precondition(another.flush() && another.latest == nil)
        try another.clear()
        let remaining = try FileManager.default.contentsOfDirectory(atPath:dir.path)
        precondition(!remaining.contains { $0.hasSuffix(".json") })
        print("PASS checkpoint limits, automatic timing, persistence, Space isolation, completed pages, expiry and clearing")
        precondition(GhostPreview.canPeek(url,flags:.option))
        precondition(!GhostPreview.canPeek(url,flags:[.option,.command]))
        precondition(!GhostPreview.canPeek(url,flags:[]))
        precondition(!GhostPreview.canPeek(URL(string:"file:///tmp/sample")!,flags:.option))
        precondition(!GhostPreview.canPeek(URL(string:"https://user:password@sample.org")!,flags:.option))
        print("PASS Quick Peek modifier and URL allowlist")

        let receiver = Receiver()
        let host = NSWindow(contentRect:NSRect(x:0,y:0,width:900,height:590),styleMask:.borderless,backing:.buffered,defer:false)
        func page(_ html: String, base:URL? = nil) async throws -> WKWebView {
            let config = WKWebViewConfiguration()
            config.websiteDataStore = .nonPersistent()
            ReadingTracker.install(in:config.userContentController,handler:receiver)
            let view = WKWebView(frame:host.frame,configuration:config)
            host.contentView = view
            view.loadHTMLString(html,baseURL:base ?? url)
            for _ in 0..<200 {
                try await Task.sleep(nanoseconds:20_000_000)
                if !view.isLoading && view.url != nil { break }
            }
            return view
        }
        let html = "<title>Test article</title><style>body{margin:0}</style><article style='height:7000px'>A long article</article>"
        let first = try await page(html)
        let isolated = try await first.evaluateJavaScript("typeof window.webkit?.messageHandlers?.vaeltrioReading") as? String
        precondition(isolated == "undefined")
        _ = try await first.evaluateJavaScript("scrollTo(0,2756)")
        for _ in 0..<60 {
            if !receiver.events.isEmpty { break }
            try await Task.sleep(nanoseconds:25_000_000)
        }
        let reported = receiver.events.last?["fraction"] as? Double ?? 0
        print("Reading progress",reported)
        precondition(abs(reported - 0.43) < 0.01 && receiver.events.last?["address"] as? String == address)
        let second = try await page(html)
        ReadingTracker.restore(mark,in:second)
        try await Task.sleep(nanoseconds:500_000_000)
        let offset = try await second.evaluateJavaScript("scrollY") as? Double ?? 0
        precondition(abs(offset - 2756) < 4)
        let before = receiver.events.count
        let sensitive = try await page(html+"<input type=password>")
        _ = try await sensitive.evaluateJavaScript("scrollTo(0,2256)")
        try await Task.sleep(nanoseconds:500_000_000)
        precondition(receiver.events.count == before)
        print("PASS WebKit scroll capture, isolated handler, fresh view restored and password exclusion",offset)
        let mediaBase = URL(string:video.address)!
        let media = try await page("<video muted></video>",base:mediaBase)
        func evaluateMedia(_ code: String) async throws -> Any {
            try await withCheckedThrowingContinuation { reply in
                media.evaluateJavaScript(code, in: nil, in: .defaultClient) { reply.resume(with: $0) }
            }
        }
        // Stub only media metadata so the isolated tracker can exercise a seek
        // without contacting YouTube or depending on an installed codec.
        _ = try await evaluateMedia("""
        const clip = document.querySelector('video');
        Object.defineProperties(clip, {
            duration:{value:158}, readyState:{value:2}, currentTime:{value:0,writable:true}
        });
        void 0
        """)
        ReadingTracker.restore(video, in:media)
        let timestamp = try await evaluateMedia("clip.currentTime") as? Double
        precondition(timestamp == 79)
        _ = try await evaluateMedia("clip.currentTime=100;clip.dispatchEvent(new Event('pause'))")
        try await Task.sleep(nanoseconds:100_000_000)
        precondition(receiver.events.last?["seconds"] as? Double == 100)
        print("PASS video seek and pause capture with simulated YouTube player metadata")
        for width in [1100,320] {
            host.setContentSize(NSSize(width:width,height:width>500 ? 680 : 545))
            let home = SpaceHome.html(space:"Science",style:.init(scene:1),links:SpaceHome.links(pins:[],history:[]),
                                      ticket:UUID(),photo:nil,resume:.init(title:"How stars form in the Orion Nebula",detail:mark.detail,fraction:mark.fraction))
            let pageView = try await page(home,base:URL(string:"about:blank"))
            let ok = try await pageView.evaluateJavaScript("document.getElementById('resume').dataset.action==='resume' && document.getElementById('progress').textContent.includes('43%') && document.documentElement.scrollWidth<=innerWidth") as? Bool
            precondition(ok == true)
            if CommandLine.arguments.count > 2 {
                let shot = WKSnapshotConfiguration()
                shot.snapshotWidth = NSNumber(value:Double(width)*0.5)
                let snap = try await pageView.takeSnapshot(configuration:shot)
                let image = NSBitmapImageRep(data:snap.tiffRepresentation!)!.representation(using:.jpeg,properties:[:])!
                try image.write(to:URL(fileURLWithPath:CommandLine.arguments[2]+"/continuity-\(width).jpg"))
            }
        }
        print("PASS dashboard resume card at full width and narrow split")
    }
}
