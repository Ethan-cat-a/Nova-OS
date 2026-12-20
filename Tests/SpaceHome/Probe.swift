import WebKit
@main @MainActor struct Probe {
    static func main() async throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        let dir = URL(fileURLWithPath:CommandLine.arguments[1])
        let links = SpaceHome.links(pins:[],history:[])
        precondition(links.count == 6)
        let test = SpaceHome.links(pins:[.init(title:"Bad",url:"javascript:alert(1)")],
                                   history:["https://sample.org/a?q=private","https://sample.org/b","https://other.org"])
        precondition(test.first?.url == "https://sample.org/")
        var flow = FlowState.fresh()
        let old = try JSONEncoder().encode(flow)
        let decoded = try JSONDecoder().decode(FlowState.self,from:old)
        precondition(decoded.activeSpace?.appearance == nil)
        let pin = UUID()
        flow.spaces[0].appearance = SpaceAppearance(scene:3,accent:4,layout:2,frequent:true,shortcuts:[pin,pin])
        var other = FlowSpaceState(name:"Other")
        other.appearance = SpaceAppearance(scene:80,accent:-10,layout:7)
        flow.spaces.append(other)
        let file = dir.appendingPathComponent("spaces.json")
        let suite = UUID().uuidString
        let defaults = UserDefaults(suiteName:suite)!
        defer { defaults.removePersistentDomain(forName:suite) }
        precondition(FlowStore.save(flow,to:defaults,fileURL:file))
        let saved = FlowStore.load(from:defaults,fileURL:file)!
        precondition(saved.spaces[0].appearance?.shortcuts == [pin] && saved.spaces[0].appearance?.layout == 2)
        precondition(saved.spaces[1].appearance == SpaceAppearance())
        print("PASS migration, independent Spaces, invalid settings, shortcuts and opt-in suggestions")
        var photo: String?
        for (index,size) in [NSSize(width:1200,height:700),NSSize(width:396,height:530),NSSize(width:820,height:474),NSSize(width:290,height:474),NSSize(width:900,height:540)].enumerated() {
            let config = WKWebViewConfiguration()
            config.websiteDataStore = .nonPersistent()
            let web = WKWebView(frame:NSRect(origin:.zero,size:size),configuration:config)
            let window = NSWindow(contentRect:web.frame,styleMask:.borderless,backing:.buffered,defer:false)
            window.contentView = web
            let name = index == 0 ? "My Space" : "</script><script>window.bad=true</script>"
            let html = SpaceHome.html(space:name,style:.init(scene:index),links:links,ticket:UUID(),photo:index == 4 ? photo : nil)
            web.loadHTMLString(html,baseURL:nil)
            for _ in 0..<150 {
                try await Task.sleep(nanoseconds:25_000_000)
                if !web.isLoading { break }
            }
            let ready = try await web.evaluateJavaScript("!window.bad && document.querySelectorAll('nav a').length===6 && document.getElementById('time').innerText.length>0 && document.documentElement.scrollWidth <= innerWidth") as? Bool
            precondition(ready == true)
            let shown = try await web.evaluateJavaScript("document.getElementById('name').textContent") as? String
            precondition(shown == name)
            let options = WKSnapshotConfiguration()
            options.snapshotWidth = NSNumber(value: size.width * 0.5)
            let shot = try await web.takeSnapshot(configuration:options)
            let jpg = NSBitmapImageRep(data:shot.tiffRepresentation!)!.representation(using:.jpeg,properties:[:])!
            let url = dir.appendingPathComponent("scene.jpg")
            try jpg.write(to:url)
            if index == 0 {
                let stored = dir.appendingPathComponent("photo.jpg")
                try SpaceHome.storePhoto(from:url,to:stored)
                photo = try Data(contentsOf:stored).base64EncodedString()
            }
            if CommandLine.arguments.count > 2 { try jpg.write(to:URL(fileURLWithPath:CommandLine.arguments[2] + "/scene-\(index).jpg")) }
            print("PASS WebKit scene",index,size)
        }
    }
}
