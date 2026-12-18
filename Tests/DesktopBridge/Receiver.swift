import AppKit

@main @MainActor
final class Probe: NSObject, NSApplicationDelegate {
    static func main() {
        let app = NSApplication.shared
        let delegate = Probe()
        app.setActivationPolicy(.prohibited)
        app.delegate = delegate
        withExtendedLifetime(delegate) { app.run() }
    }
    func applicationDidFinishLaunching(_ notification: Notification) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) { NSApp.terminate(nil) }
    }
    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            let board = NSPasteboard(name: .init("probe." + url.lastPathComponent))
            DistributedNotificationCenter.default().postNotificationName(
                .init("probe." + url.lastPathComponent), object: String(ProcessInfo.processInfo.processIdentifier),
                userInfo: nil, deliverImmediately: true
            )
            let request = VaeltrioRequest.take(url)
            let replay = VaeltrioRequest.take(url)
            let result = request.map { $0.action.rawValue + "/" + $0.attachment.extractedText } ?? "rejected"
            board.clearContents()
            board.setString(replay == nil ? result : "replayed", forType: .string)
        }
    }
}
