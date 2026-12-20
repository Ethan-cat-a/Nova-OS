import AppKit
import WebKit

/// Retain a small, session-only forest. Going back and following a new link
/// adds a sibling without discarding the first path.
final class DiscoveryTree {
    struct Visit {
        let id = UUID()
        let parent: UUID?
        let url: URL
        let title: String
    }
    private var visits: [Visit] = []
    private let items = NSMapTable<WKBackForwardListItem, NSUUID>(keyOptions: [.weakMemory, .objectPointerPersonality], valueOptions: .strongMemory)

    func visit(_ view: WKWebView, from parent: UUID?) -> UUID? {
        guard let url = view.url, ["http", "https"].contains(url.scheme ?? ""),
              let item = view.backForwardList.currentItem else { return parent }
        if let previous = items.object(forKey: item) as UUID?,
           visits.contains(where: { $0.id == previous }) { return previous }
        let node: Visit
        if let current = visits.first(where: { $0.id == parent && $0.url == url }) {
            node = current
        } else {
            let title = view.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
            node = Visit(parent: parent, url: url, title: title.isEmpty ? url.host ?? url.absoluteString : String(title.prefix(70)))
            visits.append(node)
            if visits.count > 80 { visits.removeFirst() }
        }
        items.setObject(node.id as NSUUID, forKey: item)
        return node.id
    }

    func rows() -> [(Visit, Int)] {
        let ids = Set(visits.map(\.id))
        var result: [(Visit, Int)] = []
        func append(_ visit: Visit, depth: Int) {
            result.append((visit, depth))
            for child in visits where child.parent == visit.id { append(child, depth: depth + 1) }
        }
        for root in visits.reversed() where root.parent.map(ids.contains) != true {
            append(root, depth: 0)
        }
        return result
    }
}

final class GhostPreview: NSObject, WKNavigationDelegate, NSPopoverDelegate {
    private let popover = NSPopover()
    private var pending: DispatchWorkItem?
    private var generation = 0
    private var monitor: Any?
    private weak var preview: WKWebView?
    private var openLink: (() -> Void)?
    private var splitLink: (() -> Void)?
    var openBeside: ((URL, WKWebView) -> Void)?

    static func canPeek(_ url: URL, flags: NSEvent.ModifierFlags) -> Bool {
        flags.intersection([.option, .command, .control, .shift]) == .option &&
        ["https","http"].contains(url.scheme?.lowercased() ?? "") &&
        url.host != nil && url.user == nil && url.password == nil
    }

    func quickPeek(_ url: URL, in source: WKWebView, open: @escaping (URL) -> Void) {
        dismiss()
        guard let window = source.window, allowed(url) else { return }
        var point = source.convert(window.mouseLocationOutsideOfEventStream, from: nil)
        if !source.bounds.contains(point) { point = NSPoint(x: source.bounds.midX, y: source.bounds.midY) }
        show(url, at: point, in: source, open: open)
    }

    func install(in window: NSWindow, source: @escaping () -> WKWebView?, open: @escaping (URL) -> Void) {
        window.acceptsMouseMovedEvents = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.mouseMoved, .flagsChanged, .leftMouseDown, .scrollWheel]) { [weak self, weak window] event in
            guard let self, let window, !self.popover.isShown else { return event }
            self.pending?.cancel()
            self.generation += 1
            guard event.modifierFlags.intersection([.option,.command,.control,.shift]) == .option, window.isKeyWindow,
                  event.window === window, event.type == .mouseMoved || event.type == .flagsChanged,
                  let view = source() else { return event }
            let token = self.generation
            let work = DispatchWorkItem { [weak self, weak view] in
                guard let self, let view, self.generation == token, source() === view,
                      let host = view.window, host.isKeyWindow, NSEvent.modifierFlags.contains(.option) else { return }
                let point = view.convert(host.mouseLocationOutsideOfEventStream, from: nil)
                guard view.bounds.contains(point), view.bounds.width > 0, view.bounds.height > 0 else { return }
                let x = point.x / view.bounds.width
                let y = (view.isFlipped ? point.y : view.bounds.height - point.y) / view.bounds.height
                let script = "document.elementFromPoint(innerWidth * \(x), innerHeight * \(y))?.closest('a[href]')?.href || ''"
                view.evaluateJavaScript(script, in: nil, in: .defaultClient) { [weak self, weak view] result in
                    guard let self, let view, self.generation == token, source() === view,
                          view.window?.isKeyWindow == true, NSEvent.modifierFlags.contains(.option),
                          case .success(let value) = result, let raw = value as? String,
                          let url = URL(string: raw), self.allowed(url) else { return }
                    self.show(url, at: point, in: view, open: open)
                }
            }
            self.pending = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.38, execute: work)
            return event
        }
    }

    private func allowed(_ url: URL) -> Bool {
        Self.canPeek(url, flags: .option)
    }

    private func show(_ url: URL, at point: NSPoint, in source: WKWebView, open: @escaping (URL) -> Void) {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.defaultWebpagePreferences.allowsContentJavaScript = false
        configuration.mediaTypesRequiringUserActionForPlayback = .all
        ContentBlocker.shared.install(in: configuration)
        let web = WKWebView(frame: NSRect(x: 0, y: 0, width: 440, height: 330), configuration: configuration)
        web.navigationDelegate = self
        preview = web
        let controller = NSViewController()
        controller.view = NSView(frame: NSRect(x: 0, y: 0, width: 440, height: 376))
        let label = NSTextField(labelWithString: url.host ?? "")
        label.frame = NSRect(x: 14, y: 344, width: 184, height: 19)
        label.lineBreakMode = .byTruncatingMiddle
        label.toolTip = url.absoluteString
        let button = NSButton(title: "New Tab", target: self, action: #selector(promote))
        button.frame = NSRect(x: 204, y: 337, width: 94, height: 32)
        button.toolTip = "Open this link in a new tab"
        let beside = NSButton(title: "Split View", target: self, action: #selector(promoteBeside))
        beside.frame = NSRect(x: 298, y: 337, width: 102, height: 32)
        beside.toolTip = "Open beside the original page"
        beside.isEnabled = openBeside != nil
        let close = NSButton(title: "×", target: self, action: #selector(dismiss))
        close.frame = NSRect(x: 400, y: 337, width: 34, height: 32)
        close.toolTip = "Close preview"
        for child in [web, label, button, beside, close] as [NSView] { controller.view.addSubview(child) }
        openLink = { open(url) }
        splitLink = { [weak self, weak source] in
            if let source { self?.openBeside?(url, source) }
        }
        popover.contentViewController = controller
        popover.behavior = .transient
        popover.delegate = self
        popover.show(relativeTo: NSRect(origin: point, size: NSSize(width: 1, height: 1)), of: source, preferredEdge: .maxY)
        guard popover.isShown else { releasePreview(); return }
        web.load(URLRequest(url: url))
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        let valid = action.request.url.map(allowed) == true && action.navigationType == .other && !action.shouldPerformDownload
        decisionHandler(valid ? .allow : .cancel)
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        if webView === preview { dismiss() }
    }

    @objc private func promoteBeside() {
        let action = splitLink
        dismiss()
        action?()
    }

    @objc private func promote() {
        let action = openLink
        dismiss()
        action?()
    }

    @objc func dismiss() {
        generation += 1
        pending?.cancel()
        pending = nil
        if popover.isShown { popover.close() } else { releasePreview() }
    }

    func popoverDidClose(_ notification: Notification) {
        releasePreview()
    }

    private func releasePreview() {
        preview?.navigationDelegate = nil
        preview?.stopLoading()
        preview?.removeFromSuperview()
        preview = nil
        popover.contentViewController = nil
        openLink = nil
        splitLink = nil
    }

    deinit { if let monitor { NSEvent.removeMonitor(monitor) } }
}
