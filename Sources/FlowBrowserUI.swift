import AppKit
import WebKit

/// Native drag source. Only tab UUIDs are placed on the drag pasteboard.
final class FlowDraggableTabButton: NSButton, NSDraggingSource {
    static let tabPasteboardType = NSPasteboard.PasteboardType("com.novaos.flow.tab-id")
    private var draggingTab = false
    var subtitle = "" { didSet { needsDisplay = true } }

    static func context(url: URL?, search: String?, sleeping: Bool) -> String {
        let prefix = sleeping ? "Asleep · " : ""
        if let search, !search.isEmpty { return prefix + "Search · " + search }
        guard let host = url?.host, let url else { return "Vaeltrio · Start page" }
        let domain = host.hasPrefix("www.") ? String(host.dropFirst(4)) : host
        let page = url.lastPathComponent.replacingOccurrences(of: "-", with: " ")
        return prefix + domain + (page.isEmpty || page == "/" ? "" : " › " + page)
    }

    override func draw(_ dirtyRect: NSRect) {
        guard !subtitle.isEmpty else { return super.draw(dirtyRect) }
        image?.draw(in: NSRect(x: 4, y: bounds.midY - 8, width: 16, height: 16),
                    from: .zero, operation: .sourceOver, fraction: 1, respectFlipped: true, hints: nil)
        let style = NSMutableParagraphStyle()
        style.lineBreakMode = .byTruncatingTail
        func line(_ value: String, y: CGFloat, font: NSFont, color: NSColor) {
            (value as NSString).draw(in: NSRect(x: 27, y: y, width: bounds.width - 29, height: 16),
                withAttributes: [.font: font, .foregroundColor: color, .paragraphStyle: style])
        }
        line(title, y: bounds.midY - 15, font: font ?? .systemFont(ofSize: 12), color: .labelColor)
        line(subtitle, y: bounds.midY + 1, font: .systemFont(ofSize: 10.5), color: .secondaryLabelColor)
    }

    override func mouseDragged(with event: NSEvent) {
        guard !draggingTab, let identifier, bounds.width > 0 else { return }
        let item = NSPasteboardItem()
        item.setString(identifier.rawValue, forType: Self.tabPasteboardType)
        let symbol = NSImage(systemSymbolName: "square.on.square", accessibilityDescription: "Move Tab")
        let picture = NSImage(size: NSSize(width: 195, height: 35))
        picture.lockFocus()
        NSColor.windowBackgroundColor.setFill()
        NSBezierPath(roundedRect: NSRect(x: 0, y: 0, width: 195, height: 35), xRadius: 9, yRadius: 9).fill()
        symbol?.draw(in: NSRect(x: 10, y: 8, width: 18, height: 18))
        String(title.prefix(25)).draw(in: NSRect(x: 36, y: 10, width: 154, height: 22),
                                      withAttributes: [.font: NSFont.systemFont(ofSize: 12),
                                                       .foregroundColor: NSColor.labelColor])
        picture.unlockFocus()

        let drag = NSDraggingItem(pasteboardWriter: item)
        drag.setDraggingFrame(NSRect(origin: .zero, size: picture.size), contents: picture)
        draggingTab = true
        beginDraggingSession(with: [drag], event: event, source: self)
    }

    func draggingSession(_ session: NSDraggingSession, sourceOperationMaskFor context: NSDraggingContext) -> NSDragOperation {
        .move
    }

    func draggingSession(_ session: NSDraggingSession, endedAt screenPoint: NSPoint, operation: NSDragOperation) {
        draggingTab = false
    }
}

struct FlowGalleryItem {
    let id: UUID
    let title: String
    let detail: String
    let pinned: Bool
    let webView: WKWebView?
    let isLoaded: Bool
}

/// Live, in-memory tab snapshots. Never saves snapshots to disk or preloads dormant tabs.
@MainActor
final class FlowGalleryController: NSObject {
    private var panel: NSPanel?
    private var onSelect: ((UUID) -> Void)?
    private var ids: [String: UUID] = [:]

    func show(items: [FlowGalleryItem], onSelect: @escaping (UUID) -> Void) {
        self.onSelect = onSelect
        panel?.close()
        ids.removeAll()

        let screen = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 865, height: 590),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered, defer: false
        )
        screen.title = "Vaeltrio Flow — Tab Gallery"
        screen.minSize = NSSize(width: 610, height: 370)
        screen.isReleasedWhenClosed = false
        screen.appearance = nil

        let shell = NSView()
        let heading = NSTextField(labelWithString: "YOUR TABS  ·  \(items.count) OPEN")
        heading.font = .systemFont(ofSize: 12, weight: .semibold)
        heading.textColor = .secondaryLabelColor
        heading.translatesAutoresizingMaskIntoConstraints = false

        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        scroll.translatesAutoresizingMaskIntoConstraints = false

        let grid = NSStackView()
        grid.orientation = .vertical
        grid.alignment = .leading
        grid.distribution = .fill
        grid.spacing = 12
        grid.edgeInsets = NSEdgeInsets(top: 12, left: 12, bottom: 12, right: 12)
        grid.translatesAutoresizingMaskIntoConstraints = false

        for start in stride(from: 0, to: items.count, by: 3) {
            let row = NSStackView()
            row.orientation = .horizontal
            row.alignment = .top
            row.spacing = 12
            for index in start..<min(start + 3, items.count) {
                let item = items[index]
                let title = String((item.pinned ? "📌 " : "") + item.title)
                let card = NSButton(
                    title: String(title.prefix(36)), target: self, action: #selector(selectCard(_:))
                )
                let token = UUID().uuidString
                card.identifier = NSUserInterfaceItemIdentifier(token)
                ids[token] = item.id
                card.bezelStyle = .rounded
                card.imagePosition = .imageAbove
                card.imageScaling = .scaleProportionallyDown
                card.font = .systemFont(ofSize: 12, weight: .medium)
                card.image = NSImage(systemSymbolName: item.isLoaded ? "globe" : "moon.zzz",
                                     accessibilityDescription: "Tab preview")
                card.toolTip = item.detail
                card.widthAnchor.constraint(equalToConstant: 246).isActive = true
                card.heightAnchor.constraint(equalToConstant: 164).isActive = true
                row.addArrangedSubview(card)

                // Snapshot only the previously loaded page. Snapshot failures retain an icon.
                if item.isLoaded, let webView = item.webView, !webView.isLoading {
                    let config = WKSnapshotConfiguration()
                    config.rect = CGRect(origin: .zero,
                                         size: CGSize(width: max(webView.bounds.width, 300),
                                                      height: max(webView.bounds.height, 250)))
                    config.snapshotWidth = NSNumber(value: 240)
                    webView.takeSnapshot(with: config) { [weak card] image, _ in
                        guard let image, let card else { return }
                        card.image = image
                    }
                }
            }
            grid.addArrangedSubview(row)
        }

        if items.isEmpty {
            let empty = NSTextField(labelWithString: "No tabs in this space yet.")
            empty.textColor = .secondaryLabelColor
            grid.addArrangedSubview(empty)
        }
        scroll.documentView = grid
        shell.addSubview(heading)
        shell.addSubview(scroll)
        NSLayoutConstraint.activate([
            heading.topAnchor.constraint(equalTo: shell.topAnchor, constant: 20),
            heading.leadingAnchor.constraint(equalTo: shell.leadingAnchor, constant: 22),
            scroll.leadingAnchor.constraint(equalTo: shell.leadingAnchor, constant: 12),
            scroll.trailingAnchor.constraint(equalTo: shell.trailingAnchor, constant: -12),
            scroll.topAnchor.constraint(equalTo: heading.bottomAnchor, constant: 12),
            scroll.bottomAnchor.constraint(equalTo: shell.bottomAnchor, constant: -12),
            grid.widthAnchor.constraint(greaterThanOrEqualTo: scroll.contentView.widthAnchor)
        ])
        screen.contentView = shell
        screen.center()
        panel = screen
        screen.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func selectCard(_ sender: NSButton) {
        guard let raw = sender.identifier?.rawValue, let id = ids[raw] else { return }
        panel?.close()
        onSelect?(id)
    }
}

/// Text-only, local Focus Reader. The existing page stays loaded and untouched.
@MainActor
final class FlowReaderController: NSObject {
    private var panel: NSPanel?
    private var textView: NSTextView?
    private var fontSize: CGFloat = 17

    func show(title: String, body: String, source: URL) {
        panel?.close()
        fontSize = 17
        let reader = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 790, height: 710),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered, defer: false
        )
        reader.title = "Vaeltrio Focus Reader — \(String(title.prefix(90)))"
        reader.minSize = NSSize(width: 490, height: 380)
        reader.isReleasedWhenClosed = false
        reader.appearance = nil

        let shell = NSView()
        let vertical = NSStackView()
        vertical.orientation = .vertical
        vertical.alignment = .width
        vertical.spacing = 13
        vertical.translatesAutoresizingMaskIntoConstraints = false
        shell.addSubview(vertical)
        NSLayoutConstraint.activate([
            vertical.leadingAnchor.constraint(equalTo: shell.leadingAnchor, constant: 22),
            vertical.trailingAnchor.constraint(equalTo: shell.trailingAnchor, constant: -22),
            vertical.topAnchor.constraint(equalTo: shell.topAnchor, constant: 22),
            vertical.bottomAnchor.constraint(equalTo: shell.bottomAnchor, constant: -20)
        ])

        let controls = NSStackView()
        controls.orientation = .horizontal
        controls.alignment = .centerY
        controls.spacing = 12
        let heading = NSTextField(labelWithString: "FOCUS READER")
        heading.font = .systemFont(ofSize: 12, weight: .semibold)
        heading.textColor = .secondaryLabelColor
        controls.addArrangedSubview(heading)
        let spacer = NSView()
        spacer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        controls.addArrangedSubview(spacer)
        let smaller = NSButton(title: "A−", target: self, action: #selector(decreaseFont))
        smaller.bezelStyle = .rounded
        smaller.toolTip = "Decrease text size"
        controls.addArrangedSubview(smaller)
        let larger = NSButton(title: "A+", target: self, action: #selector(increaseFont))
        larger.bezelStyle = .rounded
        larger.toolTip = "Increase text size"
        controls.addArrangedSubview(larger)
        vertical.addArrangedSubview(controls)

        let titleLabel = NSTextField(wrappingLabelWithString: String(title.prefix(200)))
        titleLabel.font = .systemFont(ofSize: 23, weight: .semibold)
        titleLabel.textColor = .labelColor
        vertical.addArrangedSubview(titleLabel)

        let origin = NSTextField(labelWithString: source.host ?? source.absoluteString)
        origin.font = .systemFont(ofSize: 12)
        origin.textColor = .secondaryLabelColor
        vertical.addArrangedSubview(origin)

        let scroll = NSScrollView()
        scroll.drawsBackground = false
        scroll.hasVerticalScroller = true
        scroll.borderType = .noBorder
        let text = NSTextView()
        text.isEditable = false
        text.isSelectable = true
        text.drawsBackground = false
        text.textContainerInset = NSSize(width: 12, height: 16)
        text.isVerticallyResizable = true
        text.isHorizontallyResizable = false
        text.autoresizingMask = [.width]
        text.textContainer?.widthTracksTextView = true
        text.string = body
        text.font = .systemFont(ofSize: fontSize)
        text.textColor = .labelColor
        scroll.documentView = text
        scroll.heightAnchor.constraint(greaterThanOrEqualToConstant: 160).isActive = true
        vertical.addArrangedSubview(scroll)

        let note = NSTextField(labelWithString: "Extracted locally from the current page · Original tab remains open")
        note.textColor = .tertiaryLabelColor
        note.font = .systemFont(ofSize: 11)
        vertical.addArrangedSubview(note)

        reader.contentView = shell
        panel = reader
        textView = text
        reader.center()
        reader.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func increaseFont() {
        fontSize = min(28, fontSize + 2)
        textView?.font = .systemFont(ofSize: fontSize)
    }

    @objc private func decreaseFont() {
        fontSize = max(12, fontSize - 2)
        textView?.font = .systemFont(ofSize: fontSize)
    }
}

/// A compact library of saved research sessions. Trails contain tab labels and URLs only.
@MainActor
final class FlowTrailsController: NSObject {
    private var panel: NSPanel?
    private var onOpen: ((UUID) -> Void)?
    private var onDelete: ((UUID) -> Void)?
    private var trailIDs: [String: UUID] = [:]

    func show(trails: [FlowTrail], onOpen: @escaping (UUID) -> Void, onDelete: @escaping (UUID) -> Void) {
        self.onOpen = onOpen
        self.onDelete = onDelete
        panel?.close()
        trailIDs.removeAll()

        let window = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 660, height: 560),
            styleMask: [.titled, .closable, .resizable],
            backing: .buffered, defer: false
        )
        window.title = "Vaeltrio Trails"
        window.minSize = NSSize(width: 500, height: 380)
        window.isReleasedWhenClosed = false
        window.appearance = nil

        let shell = NSView()
        let content = NSStackView()
        content.orientation = .vertical
        content.alignment = .width
        content.distribution = .fill
        content.spacing = 10
        content.translatesAutoresizingMaskIntoConstraints = false
        shell.addSubview(content)
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: shell.leadingAnchor, constant: 22),
            content.trailingAnchor.constraint(equalTo: shell.trailingAnchor, constant: -22),
            content.topAnchor.constraint(equalTo: shell.topAnchor, constant: 22),
            content.bottomAnchor.constraint(equalTo: shell.bottomAnchor, constant: -20)
        ])

        let heading = NSTextField(labelWithString: "YOUR RESEARCH, READY WHEN YOU ARE")
        heading.font = .systemFont(ofSize: 11, weight: .semibold)
        heading.textColor = .secondaryLabelColor
        content.addArrangedSubview(heading)

        let subtitle = NSTextField(wrappingLabelWithString: "Trails save page names and addresses on this Mac, so you can return to a topic later.")
        subtitle.font = .systemFont(ofSize: 12)
        subtitle.textColor = .secondaryLabelColor
        content.addArrangedSubview(subtitle)

        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.drawsBackground = false
        scroll.borderType = .noBorder

        let rows = NSStackView()
        rows.orientation = .vertical
        rows.alignment = .width
        rows.distribution = .fill
        rows.spacing = 8
        rows.edgeInsets = NSEdgeInsets(top: 8, left: 2, bottom: 8, right: 2)
        rows.translatesAutoresizingMaskIntoConstraints = false
        scroll.documentView = rows
        content.addArrangedSubview(scroll)

        if trails.isEmpty {
            let empty = NSTextField(wrappingLabelWithString: "No Trails saved yet. Use Spaces → Save Current Space as Trail to keep a set of pages for later.")
            empty.font = .systemFont(ofSize: 13)
            empty.textColor = .tertiaryLabelColor
            rows.addArrangedSubview(empty)
        } else {
            let dateFormatter = RelativeDateTimeFormatter()
            dateFormatter.unitsStyle = .short
            for trail in trails {
                let row = NSStackView()
                row.orientation = .horizontal
                row.alignment = .centerY
                row.distribution = .fill
                row.spacing = 12

                let labels = NSStackView()
                labels.orientation = .vertical
                labels.alignment = .leading
                labels.spacing = 3
                labels.setContentHuggingPriority(.defaultLow, for: .horizontal)

                let title = NSTextField(labelWithString: trail.name)
                title.font = .systemFont(ofSize: 14, weight: .semibold)
                title.lineBreakMode = .byTruncatingTail
                labels.addArrangedSubview(title)

                let detail = NSTextField(labelWithString: "\(trail.tabs.count) pages  ·  saved \(dateFormatter.localizedString(for: trail.savedAt, relativeTo: Date()))")
                detail.font = .systemFont(ofSize: 11)
                detail.textColor = .secondaryLabelColor
                labels.addArrangedSubview(detail)
                row.addArrangedSubview(labels)

                let add = NSButton(title: "Add to Space", target: self, action: #selector(addTrail(_:)))
                add.bezelStyle = .rounded
                add.toolTip = "Add these pages to the current Space"
                let token = UUID().uuidString
                add.identifier = NSUserInterfaceItemIdentifier(token)
                trailIDs[token] = trail.id
                row.addArrangedSubview(add)

                let remove = NSButton(
                    image: NSImage(systemSymbolName: "trash", accessibilityDescription: "Delete Trail") ?? NSImage(),
                    target: self, action: #selector(deleteTrail(_:))
                )
                remove.bezelStyle = .inline
                remove.toolTip = "Delete this Trail"
                let removeToken = UUID().uuidString
                remove.identifier = NSUserInterfaceItemIdentifier(removeToken)
                trailIDs[removeToken] = trail.id
                row.addArrangedSubview(remove)

                rows.addArrangedSubview(row)
                let separator = NSBox()
                separator.boxType = .separator
                rows.addArrangedSubview(separator)
            }
        }

        window.contentView = shell
        panel = window
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    @objc private func addTrail(_ sender: NSButton) {
        guard let token = sender.identifier?.rawValue, let id = trailIDs[token] else { return }
        panel?.close()
        onOpen?(id)
    }

    @objc private func deleteTrail(_ sender: NSButton) {
        guard let token = sender.identifier?.rawValue, let id = trailIDs[token] else { return }
        panel?.close()
        onDelete?(id)
    }
}

struct FlowCompareItem {
    let id: UUID
    let title: String
    let url: URL
}

/// Side-by-side WebKit previews of pages already open in Vaeltrio.
@MainActor
final class FlowCompareController: NSObject, WKNavigationDelegate {
    private var panel: NSPanel?
    private var pages: [FlowCompareItem] = []
    private var selectedIDs: [UUID] = []
    private var pickers: [NSPopUpButton] = []
    private var webViews: [WKWebView] = []
    private var isChangingSelection = false

    func show(pages: [FlowCompareItem], primaryID: UUID?) {
        guard pages.count >= 2 else { return }
        self.pages = pages
        panel?.close()

        let primaryIndex = pages.firstIndex(where: { $0.id == primaryID }) ?? 0
        let secondaryIndex = pages.indices.first(where: { $0 != primaryIndex }) ?? 1
        selectedIDs = [pages[primaryIndex].id, pages[secondaryIndex].id]
        pickers.removeAll()
        webViews.removeAll()

        let window = NSPanel(
            contentRect: NSRect(x: 0, y: 0, width: 1160, height: 760),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered, defer: false
        )
        window.title = "Vaeltrio Compare"
        window.minSize = NSSize(width: 740, height: 480)
        window.isReleasedWhenClosed = false
        window.appearance = nil

        let shell = NSView()
        let content = NSStackView()
        content.orientation = .vertical
        content.alignment = .width
        content.distribution = .fill
        content.spacing = 12
        content.translatesAutoresizingMaskIntoConstraints = false
        shell.addSubview(content)
        NSLayoutConstraint.activate([
            content.leadingAnchor.constraint(equalTo: shell.leadingAnchor, constant: 20),
            content.trailingAnchor.constraint(equalTo: shell.trailingAnchor, constant: -20),
            content.topAnchor.constraint(equalTo: shell.topAnchor, constant: 18),
            content.bottomAnchor.constraint(equalTo: shell.bottomAnchor, constant: -18)
        ])

        let heading = NSTextField(labelWithString: "Vaeltrio COMPARE")
        heading.font = .systemFont(ofSize: 11, weight: .semibold)
        heading.textColor = .secondaryLabelColor
        content.addArrangedSubview(heading)

        let pickerRow = NSStackView()
        pickerRow.orientation = .horizontal
        pickerRow.alignment = .centerY
        pickerRow.distribution = .fillEqually
        pickerRow.spacing = 16
        for index in 0..<2 {
            let side = NSStackView()
            side.orientation = .vertical
            side.alignment = .width
            side.spacing = 5
            let label = NSTextField(labelWithString: index == 0 ? "PAGE ONE" : "PAGE TWO")
            label.font = .systemFont(ofSize: 10, weight: .semibold)
            label.textColor = .secondaryLabelColor
            side.addArrangedSubview(label)

            let picker = NSPopUpButton(frame: .zero, pullsDown: false)
            picker.tag = index
            picker.target = self
            picker.action = #selector(changeComparedPage(_:))
            for page in pages {
                picker.addItem(withTitle: String(page.title.prefix(70)))
                picker.lastItem?.representedObject = page.id.uuidString
            }
            selectPage(pageID: selectedIDs[index], in: picker)
            pickers.append(picker)
            side.addArrangedSubview(picker)
            pickerRow.addArrangedSubview(side)
        }
        content.addArrangedSubview(pickerRow)

        let columns = NSStackView()
        columns.orientation = .horizontal
        columns.alignment = .width
        columns.distribution = .fillEqually
        columns.spacing = 10
        for _ in pages.prefix(2) {
            let configuration = WKWebViewConfiguration()
            configuration.websiteDataStore = .default()
            ContentBlocker.shared.install(in: configuration)
            let webView = WKWebView(frame: .zero, configuration: configuration)
            webView.navigationDelegate = self
            webViews.append(webView)
            columns.addArrangedSubview(webView)
        }
        content.addArrangedSubview(columns)

        window.contentView = shell
        panel = window
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        loadPage(at: 0)
        loadPage(at: 1)
    }

    private func selectPage(pageID: UUID, in picker: NSPopUpButton) {
        guard let item = picker.itemArray.first(where: { ($0.representedObject as? String) == pageID.uuidString }) else { return }
        picker.select(item)
    }

    @objc private func changeComparedPage(_ sender: NSPopUpButton) {
        guard !isChangingSelection, (0..<2).contains(sender.tag),
              let rawID = sender.selectedItem?.representedObject as? String,
              let id = UUID(uuidString: rawID), selectedIDs.count == 2 else { return }
        let index = sender.tag
        let other = 1 - index
        isChangingSelection = true
        if id == selectedIDs[other] {
            selectedIDs[other] = selectedIDs[index]
            selectPage(pageID: selectedIDs[other], in: pickers[other])
            loadPage(at: other)
        }
        selectedIDs[index] = id
        isChangingSelection = false
        loadPage(at: index)
    }

    private func loadPage(at index: Int) {
        guard selectedIDs.indices.contains(index), webViews.indices.contains(index),
              let page = pages.first(where: { $0.id == selectedIDs[index] }) else { return }
        webViews[index].load(URLRequest(url: page.url))
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        guard let url = navigationAction.request.url,
              ["http", "https"].contains(url.scheme?.lowercased() ?? "") else {
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }
}
