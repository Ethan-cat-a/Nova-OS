import AppKit

@MainActor
final class CheckpointPicker: NSObject {
    private let points: [SpaceCheckpoint]
    private let menu = NSPopUpButton(frame: .zero, pullsDown: false)
    private let summary = NSTextField(labelWithString: "")
    private let pages = NSTextView()

    init(_ points: [SpaceCheckpoint]) {
        self.points = points
        super.init()
    }

    func pick(_ name: String) -> SpaceCheckpoint? {
        let dialog = NSAlert()
        dialog.messageText = "Space Time Machine"
        dialog.informativeText = "Recover tabs from “\(name)” in a new Space. Your current tabs stay intact. Form edits and page contents aren’t saved."
        dialog.addButton(withTitle: "Recover in New Space")
        dialog.addButton(withTitle: "Cancel")
        dialog.accessoryView = makePanel()
        guard dialog.runModal() == .alertFirstButtonReturn else { return nil }
        return points[menu.indexOfSelectedItem]
    }

    func makePanel() -> NSView {
        let panel = NSView(frame: NSRect(x: 0, y: 0, width: 410, height: 272))
        menu.frame = NSRect(x: 0, y: 242, width: 410, height: 28)
        menu.setAccessibilityLabel("Checkpoint")
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.doesRelativeDateFormatting = true
        for (index, point) in points.enumerated() {
            menu.menu?.addItem(withTitle: "\(formatter.string(from:point.date))   ·   \(point.reason)", action: nil, keyEquivalent: "").tag = index
        }
        menu.target = self
        menu.action = #selector(refresh)
        menu.selectItem(at: 0)
        summary.frame = NSRect(x: 4, y: 211, width: 404, height: 20)
        summary.textColor = .secondaryLabelColor
        summary.font = .systemFont(ofSize: 12, weight: .medium)
        let list = NSScrollView(frame: NSRect(x: 1, y: 4, width: 408, height: 198))
        list.hasVerticalScroller = true
        list.autohidesScrollers = true
        list.wantsLayer = true
        list.layer?.cornerRadius = 10
        pages.frame = list.contentView.bounds
        pages.isEditable = false
        pages.isVerticallyResizable = true
        pages.autoresizingMask = [.width]
        pages.textContainer?.widthTracksTextView = true
        pages.textContainerInset = NSSize(width: 9, height: 8)
        list.documentView = pages
        for view in [menu, summary, list] as [NSView] { panel.addSubview(view) }
        refresh()
        return panel
    }

    @objc private func refresh() {
        let point = points[menu.indexOfSelectedItem]
        let mode = ["Horizontal tabs", "Sidebar", "Compact sidebar"][point.layout]
        summary.stringValue = "\(point.tabs.count) \(point.tabs.count == 1 ? "tab" : "tabs")  ·  \(mode)" + (point.split == nil ? "" : "  ·  Split View")
        let text = NSMutableAttributedString()
        for tab in point.tabs {
            let focused = tab.id == point.selected
            let prefix = focused ? "●  " : "○  "
            let name = tab.title.isEmpty ? tab.value ?? "New Tab" : tab.title
            let domain = tab.kind == "website" ? tab.value.flatMap { URL(string: $0)?.host } : nil
            let label = [domain, tab.group, tab.pinned ? "Pinned" : nil].compactMap { $0 }.joined(separator: "  ·  ")
            text.append(NSAttributedString(string: prefix + name + "\n", attributes: [
                .font: NSFont.systemFont(ofSize: 13, weight: .medium), .foregroundColor: focused ? NSColor.controlAccentColor : NSColor.labelColor]))
            text.append(NSAttributedString(string: (label.isEmpty ? "" : "     " + label) + "\n", attributes: [
                .font: NSFont.systemFont(ofSize: 11), .foregroundColor: NSColor.secondaryLabelColor]))
        }
        pages.textStorage?.setAttributedString(text)
        pages.scrollToBeginningOfDocument(nil)
    }
}
