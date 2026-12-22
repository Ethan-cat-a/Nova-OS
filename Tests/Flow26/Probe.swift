import AppKit
import WebKit
import CoreImage

@main @MainActor struct Probe {
    static func main() async throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        let dir = URL(fileURLWithPath:CommandLine.arguments[1])
        let now = Date(timeIntervalSince1970: 1784534400)
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT:0)!
        let presets = SnoozedTab.presets(now: now, calendar: calendar)
        precondition(presets.first?.1 == now.addingTimeInterval(3600))
        precondition(calendar.component(.hour, from:presets.last!.1) == 9)
        let late = calendar.date(bySettingHour:22, minute:0, second:0, of:now)!
        precondition(SnoozedTab.presets(now:late,calendar:calendar).count == 2)
        let a = FlowTabState(kind:"website", value:"https://example.com/news", title:"News", pinned:true)
        let b = FlowTabState(kind:"search", value:"galaxies", title:"Galaxies")
        let wake = now.addingTimeInterval(120)
        var space = FlowSpaceState(name:"Science",tabs:[a,b], selectedTabID:a.id)
        space.split = FlowSplit(left:a.id,right:b.id,fraction:0.52)
        precondition(!space.snooze(a.id,until:now,now:now))
        precondition(space.snooze(a.id,until:wake,now:now))
        precondition(space.split == nil && space.selectedTabID == b.id)
        precondition(space.snooze(b.id,until:now.addingTimeInterval(60),now:now))
        precondition(space.tabs.count == 1 && space.tabs[0].kind == "home")
        precondition(!space.snooze(space.tabs[0].id,until:wake,now:now))
        precondition(space.snoozed?.first?.tab.id == b.id)
        let other = FlowSpaceState(name:"Personal")
        let state = FlowState(schemaVersion:1,activeSpaceID:other.id,spaces:[space,other])
        let file = dir.appendingPathComponent("flow.json")
        let suite = UUID().uuidString
        let defaults = UserDefaults(suiteName:suite)!
        defer { defaults.removePersistentDomain(forName:suite) }
        precondition(FlowStore.save(state,to:defaults,fileURL:file))
        var restored = FlowStore.load(from:defaults,fileURL:file)!
        precondition(restored == state)
        precondition(restored.spaces[0].wakeSnoozed(at:now).isEmpty)
        precondition(restored.spaces[0].wakeSnoozed(at:now.addingTimeInterval(65)) == [b])
        precondition(restored.spaces[0].wakeSnoozed(at:wake) == [a])
        precondition(restored.spaces[0].tabs.first == a && restored.spaces[0].wakeSnoozed(at:wake).isEmpty)
        precondition(restored.activeSpace == other && restored.spaces[0].snoozed == nil)
        var full = space
        full.tabs = (0..<40).map { _ in FlowTabState() }
        precondition(full.wakeSnoozed(at:wake).isEmpty && full.snoozed?.count == 2)
        full.tabs.removeLast()
        precondition(full.wakeSnoozed(at:now,only:a.id) == [a] && full.snoozed?.count == 1)
        var unsafe = state
        unsafe.spaces[0].snoozed = [a,a,FlowTabState(kind:"website",value:"file:///tmp/example"),
            FlowTabState(kind:"website",value:"https://login:password@example.com/"),FlowTabState()].map { SnoozedTab(tab:$0,wake:wake) }
        precondition(unsafe.normalized().spaces[0].snoozed?.count == 1)
        print("PASS presets, queue persistence, split survivor, last tab, pins, order, full Space, manual wake and invalid entries")

        let watch = URL(string:"https://www.youtube.com/watch?v=abc&t=7s&list=demo&start=5")!
        let timed = PhoneLink.timed(watch,seconds:77.8)!
        precondition(timed.absoluteString == "https://www.youtube.com/watch?v=abc&list=demo&t=77s")
        precondition(PhoneLink.timed(watch,seconds:.infinity) == nil)
        precondition(PhoneLink.timed(URL(string:"https://other.example/watch?v=abc")!,seconds:5) == nil)
        for raw in ["https://user:password@example.org","https://x.org/?access_token=secret","file:///tmp/demo","javascript:alert(1)","https://x.org/#id_token=secret"] {
            precondition(!PhoneLink.allowed(URL(string:raw)!))
        }
        let detector = CIDetector(ofType:CIDetectorTypeQRCode,context:CIContext(),options:[CIDetectorAccuracy:CIDetectorAccuracyHigh])!
        for url in [timed, URL(string:"https://example.org/a%20page?q=stars%26space#heading")!] {
            let image = PhoneLink.qr(url)!
            let code = detector.features(in:CIImage(cgImage:image)).first as? CIQRCodeFeature
            precondition(code?.messageString == url.absoluteString)
        }
        print("PASS decoded exact URLs, timestamp replacement, query and fragment preservation, unsafe link blocking")

        let icon = NSImage(systemSymbolName:"globe.americas.fill",accessibilityDescription:nil)!
        let encoded = SpaceHome.iconPNG(icon)!
        precondition(NSBitmapImageRep(data:Data(base64Encoded:encoded)!)?.pixelsWide == 64)
        for width in [1100,320,290] {
            let size = NSSize(width:width,height:width>500 ? 680 : 545)
            let host = NSWindow(contentRect:NSRect(origin:.zero,size:size),styleMask:.borderless,backing:.buffered,defer:false)
            host.appearance = NSAppearance(named:.darkAqua)
            let config = WKWebViewConfiguration()
            config.websiteDataStore = .nonPersistent()
            let view = WKWebView(frame:NSRect(origin:.zero,size:size),configuration:config)
            host.contentView = view
            let hidden = width == 290
            let style = SpaceAppearance(scene:2,accent:3,hideClock:hidden,hideShortcuts:hidden,hideProgress:hidden)
            let home = SpaceHome.html(space:"Reading",style:style,links:SpaceHome.links(pins:[],history:[]),ticket:UUID(),photo:nil,
                                      resume:.init(title:"The architecture of a city",detail:"Continue reading · 64%",fraction:0.64),
                                      snoozed:3,icons:["www.google.com":encoded])
            view.loadHTMLString(home,baseURL:nil)
            for _ in 0..<200 {
                try await Task.sleep(nanoseconds:20_000_000)
                if !view.isLoading && view.url != nil { break }
            }
            let ok = try await view.evaluateJavaScript("""
            get('snoozed').dataset.action === 'snoozed' && get('count').textContent==='3' &&
            get('links').hidden===\(hidden) && get('time').hidden===\(hidden) && get('resume').hidden===\(hidden) &&
            document.querySelector('.tile img').src.startsWith('data:image/png') &&
            document.documentElement.scrollWidth<=innerWidth
            """) as? Bool
            precondition(ok == true)
            if CommandLine.arguments.count > 2 {
                let shot = WKSnapshotConfiguration()
                shot.snapshotWidth = NSNumber(value:Double(width)*0.5)
                let snap = try await view.takeSnapshot(configuration:shot)
                let image = NSBitmapImageRep(data:snap.tiffRepresentation!)!.representation(using:.jpeg,properties:[:])!
                try image.write(to:URL(fileURLWithPath:CommandLine.arguments[2]+"/flow-\(width).jpg"))
            }
        }
        print("PASS dark dashboard, local icon, snooze count, widget choices, full and narrow layouts")
    }
}
