import AppKit
import WebKit

/// The tab collection owns page state. This controller only hosts its two live views.
@MainActor
final class LiveSplit: NSObject, NSSplitViewDelegate {
    private var split: NSSplitView?
    private var panes: [(id: UUID, container: NSView)] = []
    private var monitor: Any?
    private var selected: UUID?
    var didResize: (() -> Void)?
    var layout: (left: UUID, right: UUID, fraction: CGFloat)? {
        guard let split, panes.count == 2, split.bounds.width > 0 else { return nil }
        return (panes[0].id, panes[1].id, panes[0].container.frame.width / split.bounds.width)
    }

    func splitViewDidResizeSubviews(_ notification: Notification) {
        guard let sender = notification.object as? NSSplitView, sender === split else { return }
        didResize?()
    }

    var isOpen: Bool { split != nil }
    func contains(_ id: UUID) -> Bool { panes.contains { $0.id == id } }
    func other(_ id: UUID) -> UUID? {
        guard contains(id) else { return nil }
        return panes.first { $0.id != id }?.id
    }

    func show(in host: NSView, left: (UUID, WKWebView), right: (UUID, WKWebView), fraction: CGFloat = 0.5, focus: @escaping (UUID) -> Void) {
        guard left.0 != right.0, left.1 !== right.1 else { return }
        close()
        host.subviews.forEach { $0.removeFromSuperview() }
        let split = NSSplitView(frame: host.bounds)
        self.split = split
        split.isVertical = true
        split.dividerStyle = .thin
        split.autoresizingMask = [.width, .height]
        split.delegate = self
        host.addSubview(split)
        for (id, page) in [left, right] {
            let pane = NSView(frame: NSRect(x: 0, y: 0, width: host.bounds.width / 2, height: host.bounds.height))
            pane.wantsLayer = true
            pane.layer?.cornerRadius = 6
            split.addArrangedSubview(pane)
            page.translatesAutoresizingMaskIntoConstraints = false
            pane.addSubview(page)
            NSLayoutConstraint.activate([
                page.leadingAnchor.constraint(equalTo: pane.leadingAnchor, constant: 2),
                page.trailingAnchor.constraint(equalTo: pane.trailingAnchor, constant: -2),
                page.topAnchor.constraint(equalTo: pane.topAnchor, constant: 2),
                page.bottomAnchor.constraint(equalTo: pane.bottomAnchor, constant: -2)
            ])
            panes.append((id, pane))
        }
        split.adjustSubviews()
        split.setPosition(host.bounds.width * fraction, ofDividerAt: 0)
        highlight(left.0)
        monitor = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .keyUp]) { [weak self] event in
            guard let self, let window = self.split?.window, event.window === window else { return event }
            let pane = self.panes.first { item in
                if event.type == .keyUp {
                    return (window.firstResponder as? NSView)?.isDescendant(of: item.container) == true
                }
                return item.container.bounds.contains(item.container.convert(event.locationInWindow, from: nil))
            }
            if let pane, pane.id != self.selected { focus(pane.id) }
            return event
        }
    }

    func highlight(_ id: UUID) {
        selected = id
        for item in panes {
            item.container.layer?.borderColor = NSColor.controlAccentColor.cgColor
            item.container.layer?.borderWidth = item.id == id ? 2 : 0
        }
    }

    func splitView(_ splitView: NSSplitView, constrainSplitPosition position: CGFloat, ofSubviewAt index: Int) -> CGFloat {
        let minimum = min(180, splitView.bounds.width * 0.35)
        return min(max(minimum, position), splitView.bounds.width - minimum)
    }

    func close() {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        split?.delegate = nil
        for item in panes { item.container.subviews.forEach { $0.removeFromSuperview() } }
        split?.removeFromSuperview()
        split = nil
        panes = []
        selected = nil
    }
}
