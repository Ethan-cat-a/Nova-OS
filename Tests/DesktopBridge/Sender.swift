import AppKit
import WebKit

@MainActor
final class ShortcutProbe: NSObject {
    var sender: String?
    @objc func receive(_ notification: Notification) { sender = notification.object as? String }
}

@main @MainActor
struct Sender {
    static func main() async throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        let app = URL(fileURLWithPath: CommandLine.arguments[1])
        let source = URL(string: "https://user:pw@example.org/lecture?q=private#part")!
        precondition(DesktopAction.source(source) == "https://example.org/lecture")
        precondition(DesktopAction.source(URL(string: "file:///example")!) == nil)
        precondition(DesktopBridge.prepare(.ask, text: " ") == nil)
        precondition(DesktopBridge.prepare(.ask, text: String(repeating: "a", count: 15001)) == nil)
        let page = WKWebView(frame: NSMakeRect(0, 0, 600, 420))
        page.loadHTMLString("<body>Outside<article>Lecture notes</article><aside>Highlighted passage</aside></body>",
                            baseURL: URL(string: "https://example.test"))
        for _ in 0..<100 where page.isLoading || page.url == nil { try await Task.sleep(nanoseconds: 50000000) }
        let empty = try await page.evaluateJavaScript(DesktopAction.patch.script) as? String
        precondition(empty == "")
        let fallback = try await page.evaluateJavaScript(DesktopAction.ask.script) as? String
        precondition(fallback == "Lecture notes")
        _ = try await page.evaluateJavaScript("getSelection().selectAllChildren(document.querySelector('aside'));true")
        for action in DesktopAction.allCases {
            let result = try await page.evaluateJavaScript(action.script) as? String
            precondition(result == (action == .study ? "Lecture notes" : "Highlighted passage"))
        }
        print("Passed source redaction, size limits, article and selection extraction")
        var running: NSRunningApplication?
        defer { running?.terminate() }
        for index in 0..<6 {
            let action = DesktopAction.allCases[index % 4]
            let text = "Test passage · 🪁 " + String(index)
            let created = Date().addingTimeInterval(index == 4 ? -60 : index == 5 ? 120 : 0)
            let url = DesktopBridge.prepare(action, text: text, created: created)!
            precondition(!url.absoluteString.contains("passage"))
            let ack = NSPasteboard(name: .init("probe." + url.lastPathComponent))
            defer {
                ack.releaseGlobally()
                NSPasteboard(name: .init("com.novaos.desktop." + url.lastPathComponent)).releaseGlobally()
            }
            let probe = ShortcutProbe()
            DistributedNotificationCenter.default().addObserver(probe, selector: #selector(ShortcutProbe.receive(_:)),
                name: .init("probe." + url.lastPathComponent), object: nil, suspensionBehavior: .deliverImmediately)
            defer { DistributedNotificationCenter.default().removeObserver(probe) }
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = false
            configuration.addsToRecentItems = false
            running = try await NSWorkspace.shared.open([url], withApplicationAt: app, configuration: configuration)
            for _ in 0..<120 where probe.sender == nil || ack.string(forType: .string) == nil { try await Task.sleep(nanoseconds: 50000000) }
            guard let running, probe.sender == String(running.processIdentifier) else {
                print("Sandboxed shortcut notification failed")
                exit(1)
            }
            let expected = index < 4 ? action.rawValue + "/" + text : "rejected"
            guard ack.string(forType: .string) == expected else {
                print("Failed delivery", index, ack.string(forType: .string) ?? "no acknowledgement")
                exit(1)
            }
            print("Passed", index, action.rawValue, index < 4 ? "and replay rejection" : "timestamp rejection")
        }
    }
}
