import AppKit
import WebKit

enum DesktopAction: String, CaseIterable {
    case ask, study, patch, context

    var label: String {
        switch self {
        case .ask: return "Ask Caelvyr Bubble"
        case .study: return "Create Study Guide in Caelvyr"
        case .patch: return "Open Repo / Patch in Caelvyr"
        case .context: return "Share Tab with Caelvyr"
        }
    }

    var detail: (String, String) {
        switch self {
        case .ask: return ("Explain a selection or page in the floating assistant", "bubble.left")
        case .study: return ("Prepare an editable study guide for DOCX or PDF export", "book")
        case .patch: return ("Review a selected error or diff with local project files", "arrow.triangle.branch")
        case .context: return ("Review this tab in Caelvyr", "safari")
        }
    }

    var script: String {
        let selected = "window.getSelection()?.toString().trim() || ''"
        let article = "(document.querySelector('article') || document.querySelector('main') || document.body)?.innerText.trim() || ''"
        switch self {
        case .context, .patch: return "(\(selected)).slice(0,12000)"
        case .ask: return "(\(selected) || \(article)).slice(0,12000)"
        case .study: return "(\(article)).slice(0,12000)"
        }
    }

    static func source(_ url: URL) -> String? {
        guard ["http","https"].contains(url.scheme), url.host != nil,
              var parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return nil }
        parts.user = nil
        parts.password = nil
        parts.query = nil
        parts.fragment = nil
        return parts.string
    }
}

@MainActor
final class DesktopBridge: NSObject {
    static let identifier = "com.novatechnologies.novacopilot"
    var page: () -> WKWebView? = { nil }
    private var generation = UUID()
    private var reviewing = false
    private var outstanding = Set<String>()

    func stop() {
        DistributedNotificationCenter.default().removeObserver(self)
        for id in outstanding {
            NSPasteboard(name: .init("com.novaos.desktop." + id)).releaseGlobally()
        }
        outstanding.removeAll()
    }

    var companion: URL? {
        let app = NSRunningApplication.runningApplications(withBundleIdentifier: Self.identifier).first?.bundleURL
            ?? NSWorkspace.shared.urlForApplication(withBundleIdentifier: Self.identifier)
        guard let app, let bundle = Bundle(url: app), bundle.bundleIdentifier == Self.identifier,
              bundle.object(forInfoDictionaryKey: "VaeltrioBridgeVersion") as? Int == 1 else { return nil }
        return app
    }

    func start() {
        DistributedNotificationCenter.default().addObserver(self, selector: #selector(request(_:)),
            name: .init("com.novaos.desktop.capture.v1"), object: nil, suspensionBehavior: .deliverImmediately)
    }

    func invalidate() { generation = UUID() }

    @objc private func request(_ note: Notification) {
        guard NSApp.isActive, NSApp.modalWindow == nil, let sender = note.object as? String,
              NSRunningApplication.runningApplications(withBundleIdentifier: Self.identifier)
                .contains(where: { String($0.processIdentifier) == sender }) else { return }
        capture(.context)
    }

    func capture(_ action: DesktopAction) {
        guard !reviewing else { return }
        guard companion != nil else { return notice("Open a compatible version of Caelvyr Desktop first.") }
        guard let view = page(), view.configuration.websiteDataStore.isPersistent,
              !view.isLoading, let url = view.url, let source = DesktopAction.source(url) else {
            return notice("Wait for a regular webpage to finish loading. Private and internal tabs stay in Vaeltrio.")
        }
        invalidate()
        let ticket = generation
        view.evaluateJavaScript(action.script, in: nil, in: .defaultClient) { [weak self, weak view] result in
            guard let self, let view, self.page() === view, view.url == url, self.generation == ticket else { return }
            let excerpt = (try? result.get()) as? String ?? ""
            self.review(action, text: excerpt, source: source, view: view, url: url, ticket: ticket)
        }
    }

    private func review(_ action: DesktopAction, text: String, source: String, view: WKWebView, url: URL, ticket: UUID) {
        reviewing = true
        defer { reviewing = false }
        let alert = NSAlert()
        alert.messageText = action.label
        alert.informativeText = text.isEmpty
            ? "No selection found. Paste a passage, PDF text or diff below. Remove anything private before sharing."
            : "Review the title, address and excerpt below. Only this editable text goes to Caelvyr Desktop."
        let scroll = NSScrollView(frame: NSRect(x: 0, y: 0, width: 440, height: 216))
        scroll.hasVerticalScroller = true
        scroll.borderType = .bezelBorder
        let editor = NSTextView(frame: scroll.contentView.bounds)
        editor.isRichText = false
        editor.isAutomaticLinkDetectionEnabled = false
        editor.font = .systemFont(ofSize: 13)
        editor.textContainerInset = NSSize(width: 8, height: 8)
        editor.autoresizingMask = [.width]
        editor.isVerticallyResizable = true
        editor.textContainer?.widthTracksTextView = true
        editor.string = String((view.title ?? "Vaeltrio").prefix(240)) + "\n" + String(source.prefix(1024)) + "\n\n" + text
        if action == .patch && text.isEmpty { editor.string = "" }
        scroll.documentView = editor
        alert.accessoryView = scroll
        alert.addButton(withTitle: "Continue in Caelvyr")
        alert.addButton(withTitle: "Cancel")
        alert.window.initialFirstResponder = editor
        while alert.runModal() == .alertFirstButtonReturn {
            guard generation == ticket, page() === view, view.url == url, !view.isLoading, let app = companion else {
                return notice("This tab or Caelvyr changed. Open the command again.")
            }
            let reviewed = editor.string.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !reviewed.isEmpty, reviewed.utf16.count <= 15000 else {
                alert.informativeText = "Enter between 1 and 15,000 characters before continuing."
                continue
            }
            deliver(action, text: reviewed, app: app)
            break
        }
    }

    private func deliver(_ action: DesktopAction, text: String, app: URL) {
        guard let url = Self.prepare(action, text: text) else {
            return notice("Couldn’t prepare the handoff.")
        }
        let id = url.lastPathComponent
        outstanding.insert(id)
        DispatchQueue.main.asyncAfter(deadline: .now() + 45) { [weak self] in
            if self?.outstanding.remove(id) != nil {
                NSPasteboard(name: .init("com.novaos.desktop." + id)).releaseGlobally()
            }
        }
        Task {
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.addsToRecentItems = false
            do {
                _ = try await NSWorkspace.shared.open([url], withApplicationAt: app, configuration: configuration)
            } catch {
                NSPasteboard(name: .init("com.novaos.desktop." + url.lastPathComponent)).clearContents()
                notice("Couldn’t open Caelvyr. Check the desktop installation.")
            }
        }
    }

    static func prepare(_ action: DesktopAction, text: String, created: Date = Date()) -> URL? {
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, text.utf16.count <= 15000 else { return nil }
        let id = UUID().uuidString
        let envelope: [String: Any] = ["action": action.rawValue, "text": text, "created": created]
        guard let data = try? PropertyListSerialization.data(fromPropertyList: envelope, format: .binary, options: 0),
              let url = URL(string: "com.novatechnologies.novacopilot://vaeltrio/" + id) else { return nil }
        let board = NSPasteboard(name: .init("com.novaos.desktop." + id))
        board.clearContents()
        guard board.setData(data, forType: .init("com.novaos.desktop.context")) else {
            board.releaseGlobally()
            return nil
        }
        return url
    }

    private func notice(_ text: String) {
        let alert = NSAlert()
        alert.messageText = "Vaeltrio and Caelvyr"
        alert.informativeText = text
        alert.runModal()
    }
}
