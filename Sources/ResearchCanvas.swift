import SwiftUI
import WebKit
import UniformTypeIdentifiers

@MainActor
final class ResearchCanvas: ObservableObject {
    struct Candidate {
        let title: String
        let url: URL
        let view: WKWebView
    }

    @Published var board = ResearchBoard() {
        didSet { scheduleWrite() }
    }
    @Published var status = ""
    @Published var collecting = false
    @Published private(set) var name: String
    func rename(_ value: String) { name = value; panel?.title = "Research Canvas · " + value }
    let file: URL?
    private var pending: DispatchWorkItem?
    private var panel: NSWindow?
    private var active = true
    private var writable = true
    private var dirty = false
    var jump: (ResearchBoard.Source) -> Void = { _ in }
    var refreshMarks: (String) -> Void = { _ in }
    var canSave: Bool { active && writable }

    func highlight(_ source: ResearchBoard.Source) {
        guard canSave else { status = "Cannot open this Space’s research file."; return }
        guard board.saveHighlight(source) else {
            status = board.highlights.count >= ResearchBoard.highlightLimit
                ? "Highlight limit reached. Remove one to continue." : "Already highlighted."
            return
        }
        if flush() { status = "Highlight saved on this Mac." }
        refreshMarks(source.address)
    }

    func removeHighlight(_ source: ResearchBoard.Source) {
        let alert = NSAlert()
        alert.messageText = "Remove this highlight and its note?"
        alert.addButton(withTitle:"Remove")
        alert.addButton(withTitle:"Cancel")
        guard alert.runModal() == .alertFirstButtonReturn, canSave else { return }
        board.highlights.removeAll { $0.id == source.id }
        status = ""
        flush()
        refreshMarks(source.address)
    }

    var candidates: () -> [Candidate] = { [] }
    var open: (URL) -> Void = { _ in }
    var share: (DesktopAction, String) -> Void = { _,_ in }

    static func location(_ space: UUID) -> URL? {
        FlowStore.applicationSupportURL?.deletingLastPathComponent()
            .appendingPathComponent("Research").appendingPathComponent(space.uuidString + ".json")
    }

    init(name: String, file: URL?) {
        self.name = name
        self.file = file
        guard let file else { writable = false; return }
        if FileManager.default.fileExists(atPath: file.path) {
            do {
                board = try JSONDecoder().decode(ResearchBoard.self, from: Data(contentsOf:file))
            } catch {
                writable = false
            }
        }
    }

    func show() {
        guard writable else {
            let alert = NSAlert()
            alert.messageText = "Couldn’t open this canvas"
            alert.informativeText = "Check the Research folder in Application Support. The existing file was left untouched."
            alert.runModal()
            return
        }
        if panel == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: BoardView(model:self)))
            window.title = "Research Canvas · " + name
            window.isReleasedWhenClosed = false
            window.styleMask.insert(.resizable)
            window.setContentSize(NSSize(width:910,height:620))
            window.center()
            panel = window
        }
        panel?.makeKeyAndOrderFront(nil)
    }

    private func scheduleWrite() {
        guard active && writable else { return }
        dirty = true
        pending?.cancel()
        let item = DispatchWorkItem { [weak self] in self?.flush() }
        pending = item
        DispatchQueue.main.asyncAfter(deadline:.now() + 0.35, execute:item)
    }

    @discardableResult func flush() -> Bool {
        pending?.cancel()
        pending = nil
        guard dirty else { return true }
        guard writable, let file else { return false }
        do {
            try FileManager.default.createDirectory(at:file.deletingLastPathComponent(), withIntermediateDirectories:true,
                                                    attributes:[.posixPermissions:0o700])
            try JSONEncoder().encode(board).write(to:file,options:.atomic)
            dirty = false
            if status == Self.saveError { status = "" }
            return true
        } catch { status = Self.saveError; return false }
    }
    private static let saveError = "Save failed. Export your work before closing."

    func closeIfKey() -> Bool {
        guard let panel, panel.isKeyWindow else { return false }
        if flush() { panel.close() }
        return true
    }

    func end() {
        active = false
        pending?.cancel()
        panel?.close()
        panel = nil
    }

    func chooseTabs() {
        guard !collecting else { return }
        let options = candidates()
        guard !options.isEmpty else {
            status = "Open a website and let it finish loading first."
            return
        }
        let alert = NSAlert()
        alert.messageText = "Add sources from open tabs"
        alert.informativeText = "Save selected text or a page excerpt and a link without query parameters on this Mac. Choose up to \(ResearchBoard.limit - board.sources.count) more."
        let scroll = NSScrollView(frame:NSRect(x:0,y:0,width:430,height:min(310,options.count * 30)))
        scroll.hasVerticalScroller = true
        let list = VelocityStack(frame:NSRect(x:0,y:0,width:405,height:options.count * 30))
        list.orientation = .vertical
        list.alignment = .leading
        list.spacing = 4
        let checks = options.map { item in
            let check = NSButton(checkboxWithTitle: (item.url.host ?? "") + "  ·  " + item.title, target:nil, action:nil)
            check.lineBreakMode = .byTruncatingTail
            check.widthAnchor.constraint(equalToConstant:395).isActive = true
            check.toolTip = DesktopAction.source(item.url)
            list.addArrangedSubview(check)
            return check
        }
        scroll.documentView = list
        alert.accessoryView = scroll
        alert.addButton(withTitle:"Add Selected")
        alert.addButton(withTitle:"Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let picked = zip(options,checks).compactMap { $1.state == .on ? $0 : nil }
        guard !picked.isEmpty, picked.count + board.sources.count <= ResearchBoard.limit else {
            status = "Choose between 1 and \(ResearchBoard.limit - board.sources.count) tabs."
            return
        }
        collect(picked)
    }

    func collect(_ items: [Candidate]) {
        guard active, writable, !collecting else { return }
        guard board.sources.count < ResearchBoard.limit else {
            status = "Canvas full. Remove a source to add another."
            return
        }
        collecting = true
        status = "Collecting excerpts…"
        Task { @MainActor in
            defer { collecting = false }
            var added = 0
            for item in items {
                guard active else { return }
                guard let address = DesktopAction.source(item.url), current(item) else { continue }
                let excerpt = try? await item.view.evaluateJavaScript(DesktopAction.ask.script, in:nil, contentWorld:.defaultClient) as? String
                guard active, current(item), let excerpt, !excerpt.isEmpty else { continue }
                let source = ResearchBoard.Source(title:String(item.title.prefix(160)), address:address,
                                                  excerpt:String(excerpt.prefix(2500)))
                if board.add(source) { added += 1 }
            }
            status = "Added \(added) of \(items.count). " + (added == items.count ? "" : "Skipped duplicates, unavailable pages or full canvas.")
            flush()
        }
    }

    private func current(_ item: Candidate) -> Bool {
        !item.view.isLoading && item.view.configuration.websiteDataStore.isPersistent &&
            item.view.url == item.url && candidates().contains { $0.view === item.view && $0.url == item.url }
    }

    func remove(_ id: UUID) {
        let alert = NSAlert()
        alert.messageText = "Remove this source and its notes?"
        alert.informativeText = "The original tab stays open."
        alert.addButton(withTitle:"Remove")
        alert.addButton(withTitle:"Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        board.sources.removeAll { $0.id == id }
        status = ""
    }

    func export() {
        let save = NSSavePanel()
        save.nameFieldStringValue = "Research Canvas.md"
        save.allowedContentTypes = [UTType(filenameExtension:"md") ?? .plainText]
        guard save.runModal() == .OK, let url = save.url else { return }
        do {
            try board.markdown.write(to:url,atomically:true,encoding:.utf8)
            status = "Exported " + url.lastPathComponent
        } catch { status = "Couldn’t export. Choose another destination." }
    }
}

private struct BoardView: View {
    @ObservedObject var model: ResearchCanvas
    var body: some View {
        VStack(spacing:0) {
            HStack(spacing:14) {
                Image(systemName:"books.vertical.fill").font(.title).foregroundStyle(.indigo)
                VStack(alignment:.leading) {
                    Text("Research Canvas").font(.title2.bold())
                    Text("\(model.board.sources.count) of \(ResearchBoard.limit) sources · Saved on this Mac")
                        .font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Button { model.chooseTabs() } label: { Label("Add Tabs",systemImage:"plus") }
                    .buttonStyle(.borderedProminent).disabled(model.collecting || model.board.sources.count >= ResearchBoard.limit)
                Button("Export Markdown") { model.export() }
            }.padding(20)
            Divider()
            HSplitView {
                ScrollView {
                    if !model.board.highlights.isEmpty {
                        DisclosureGroup("Saved highlights (\(model.board.highlights.count))") {
                            LazyVStack(alignment:.leading,spacing:12) {
                                ForEach(model.board.highlights) { mark in
                                    VStack(alignment:.leading,spacing:4) {
                                        Button(mark.title) { model.jump(mark) }.buttonStyle(.link).lineLimit(1)
                                        Text(mark.excerpt).lineLimit(3).textSelection(.enabled)
                                        if !mark.note.isEmpty { Text(mark.note).foregroundStyle(.secondary) }
                                    }
                                    Divider()
                                }
                            }.padding(10)
                        }.padding(16)
                    }
                    if model.board.sources.isEmpty && model.board.highlights.isEmpty {
                        VStack(spacing:12) {
                            Image(systemName:"text.book.closed").font(.largeTitle).foregroundStyle(.secondary)
                            Text("Start with a source").font(.headline)
                            Text("Choose Add Tabs to collect a passage or page excerpt. Select text on a page first to keep a specific quote.")
                                .foregroundStyle(.secondary).multilineTextAlignment(.center).frame(maxWidth:330)
                        }.frame(maxWidth:.infinity).padding(.top,90)
                    }
                    VStack(spacing:14) {
                        ForEach($model.board.sources) { $source in
                            VStack(alignment:.leading,spacing:10) {
                                HStack {
                                    if let number = model.board.sources.firstIndex(where: { $0.id == source.id }) {
                                        Text("[\(number + 1)]").font(.headline.monospacedDigit()).foregroundStyle(.indigo)
                                    }
                                    VStack(alignment:.leading,spacing:3) {
                                        Text(URL(string:source.address)?.host ?? "Website").font(.caption).foregroundStyle(.secondary)
                                        Text(source.title).font(.headline).lineLimit(2)
                                    }
                                    Spacer()
                                    Button { model.remove(source.id) } label: { Image(systemName:"trash") }
                                        .buttonStyle(.borderless).help("Remove source")
                                }
                                Button(source.address) {
                                    if let url = URL(string:source.address), DesktopAction.source(url) == source.address { model.open(url) }
                                }.buttonStyle(.link).lineLimit(1).truncationMode(.middle)
                                if source.excerpt.count > 440 {
                                    Text(String(source.excerpt.prefix(400)) + "…").textSelection(.enabled).lineSpacing(3)
                                    DisclosureGroup("Full excerpt") {
                                        Text(source.excerpt).textSelection(.enabled).lineSpacing(3)
                                    }
                                } else {
                                    Text(source.excerpt).textSelection(.enabled).lineSpacing(3)
                                }
                                TextField("Add a note to this source",text:$source.note,axis:.vertical)
                                    .textFieldStyle(.roundedBorder)
                            }.frame(maxWidth:.infinity,alignment:.leading).padding(16)
                                .background(.background,in:RoundedRectangle(cornerRadius:12))
                        }
                    }.padding(16)
                }.frame(minWidth:380,maxWidth:.infinity,maxHeight:.infinity)
                    .background(Color(nsColor:.underPageBackgroundColor))
                VStack(alignment:.leading,spacing:12) {
                    Label("My notes",systemImage:"square.and.pencil").font(.headline)
                    TextEditor(text:$model.board.notes).font(.body).padding(8)
                        .background(Color(nsColor:.textBackgroundColor),in:RoundedRectangle(cornerRadius:8))
                    Divider()
                    Text("Caelvyr").font(.headline)
                    Text("Review the excerpts and notes before sharing. Long entries are shortened for review.")
                        .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
                    Button("Compare Sources…") { model.share(.ask,model.board.draft(study:false)) }
                        .disabled(model.board.sources.count < 2 || model.collecting)
                    Button("Create Study Guide…") { model.share(.study,model.board.draft(study:true)) }
                        .disabled(model.board.sources.isEmpty || model.collecting)
                }.padding(18).frame(minWidth:260,idealWidth:300,maxWidth:420)
            }
            if !model.status.isEmpty {
                Divider()
                Text(model.status).font(.callout).frame(maxWidth:.infinity,alignment:.leading).padding(10)
            }
        }.frame(minWidth:740,minHeight:460)
    }
}
