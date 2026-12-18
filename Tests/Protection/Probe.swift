import WebKit

@main @MainActor
struct Probe {
    static func main() async throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        let blocker = ContentBlocker.shared
        let port = CommandLine.arguments[1]
        await withCheckedContinuation { c in blocker.start { c.resume() } }
        precondition(blocker.enabled && blocker.failure == nil)
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        blocker.install(in: config)
        let web = WKWebView(frame: NSRect(x: 0,y: 0,width: 620,height: 480),configuration: config)
        func check(_ settings: ProtectionSettings, hidden: Bool, label: String) async throws {
            await withCheckedContinuation { c in blocker.apply(settings) { c.resume() } }
            precondition(blocker.failure == nil)
            let url = URL(string: "http://localhost:\(port)/\(UUID())")!
            web.load(URLRequest(url: url))
            for _ in 0..<120 where web.isLoading || web.url != url { try await Task.sleep(nanoseconds: 50000000) }
            let js = """
            [!!window.normalLoaded, !!window.adLoaded, getComputedStyle(document.querySelector('.ad-banner')).display === 'none',document.querySelector('main').offsetHeight>0]
            """
            let values = try await web.evaluateJavaScript(js) as? [Bool]
            print(label,values as Any)
            guard values == [true,!hidden,hidden,true] else { exit(1) }
        }
        try await check(.init(), hidden: true, label: "default")
        try await check(.init(exceptions: ["other.localhost"]), hidden: true, label: "unrelated exception")
        try await check(.init(exceptions: ["localhost"]), hidden: false, label: "allow site")
        try await check(.init(ads:false), hidden: false, label: "trackers only")
        try await check(.init(trackers:false), hidden: true, label: "ads only")
        try await check(.init(ads:false,trackers:false), hidden: false, label: "disabled")
        try await check(.init(), hidden: true, label: "resumed")

        // Exercise the actual domain patterns against loopback without contacting any ad service.
        let store = WKContentRuleListStore.default()!
        for (settings, host) in [(ProtectionSettings(trackers: false), "doubleclick.net"),
                                  (ProtectionSettings(ads: false), "google-analytics.com")] {
            let json = try settings.json()
            let original = host.replacingOccurrences(of: ".", with: "\\\\.")
            precondition(json.contains(original))
            let local = json.replacingOccurrences(of: original, with: "127\\\\.0\\\\.0\\\\.1")
            let id = UUID().uuidString
            let rules = try await store.compileContentRuleList(forIdentifier: id, encodedContentRuleList: local)!
            let testConfig = WKWebViewConfiguration()
            testConfig.websiteDataStore = .nonPersistent()
            testConfig.userContentController.add(rules)
            let view = WKWebView(frame: web.bounds, configuration: testConfig)
            for domain in ["localhost","127.0.0.1"] {
                let url = URL(string: "http://\(domain):\(port)/\(UUID())")!
                view.load(URLRequest(url: url))
                for _ in 0..<120 where view.isLoading || view.url != url { try await Task.sleep(nanoseconds: 50000000) }
                let loaded = try await view.evaluateJavaScript("!!window.normalLoaded") as? Bool
                guard loaded == (domain == "127.0.0.1") else { print("Failed", host, domain, loaded as Any); exit(1) }
            }
            try await store.removeContentRuleList(forIdentifier: id)
            print("Third-party blocking and first-party access passed for", host)
        }
    }
}
