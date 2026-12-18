import SwiftUI
import WebKit

// Prefer the property wrapper on Command Line Tools installations without SwiftUIMacros.
private typealias LocalState<Value> = SwiftUI.State<Value>

struct MemoryVisit: Identifiable {
    let id: UUID
    let title: String
    let url: URL
    let date: Date
    let color: String?

    func matches(_ input: String) -> Bool {
        let calendar = Calendar.current
        let now = Date()
        let weekday = calendar.component(.weekday, from: date)
        let weekdays = ["sunday","monday","tuesday","wednesday","thursday","friday","saturday"]
        let day = weekdays[weekday - 1]
        let dateText = date.formatted(date: .long, time: .omitted)
        let haystack = [title, url.absoluteString, dateText, color ?? ""].joined(separator: " ")
        let filler = Set(["the","that","a","i","visited","on","site","website","page","from","it","was","last"])
        let words = input.lowercased().split(whereSeparator: { $0.isWhitespace }).map(String.init)
        if words.isEmpty { return true }
        return words.allSatisfy { word in
            if filler.contains(word) { return true }
            if word == "today" { return calendar.isDateInToday(date) }
            if word == "yesterday" { return calendar.isDateInYesterday(date) }
            if word == day {
                if !words.contains("last") { return true }
                let days = (calendar.component(.weekday, from: now) - weekday + 6) % 7 + 1
                return calendar.date(byAdding: .day, value: -days, to: now).map { calendar.isDate(date, inSameDayAs: $0) } ?? false
            }
            if weekdays.contains(word) { return false }
            return haystack.localizedCaseInsensitiveContains(word)
        }
    }
}

struct StudyDeck: Codable, Identifiable {
    struct Card: Codable {
        let prompt: String
        let answer: String
    }
    var id = UUID()
    let title: String
    let url: URL
    let cards: [Card]
    var note = ""

    static func makeCards(_ text: String) -> [Card] {
        var used = Set<String>()
        var result: [Card] = []
        let sentences = text.replacingOccurrences(of: #"([.!?])\s+"#, with: "$1\n", options: .regularExpression)
        for line in sentences.split(separator: "\n") {
            let sentence = String(line).trimmingCharacters(in: .whitespacesAndNewlines)
            guard (40...350).contains(sentence.count) else { continue }
            let tokens = sentence.split { !$0.isLetter && !$0.isNumber }.map(String.init)
            let choices = tokens.filter { ($0.count >= 5 || Int($0) != nil) && !used.contains($0.lowercased()) }
            guard let answer = choices.max(by: { $0.count < $1.count }) else { continue }
            used.insert(answer.lowercased())
            result.append(Card(prompt: sentence.replacingOccurrences(of: answer, with: "______", options: .caseInsensitive), answer: answer))
            if result.count == 12 { break }
        }
        return result
    }
}

struct PageWatch: Codable, Identifiable {
    var id = UUID()
    let title: String
    let url: URL
    let selector: String
    var baseline: String
    var latest: String
    var checked: Date?
    var failed = false
    var paused = false
    var changed: Bool { latest != baseline }
}

@MainActor
final class Intelligence: NSObject, ObservableObject, WKNavigationDelegate {
    enum Section: String, CaseIterable { case memory = "Memory Map", study = "Study Mode", watches = "Watchlist" }
    struct Library: Codable {
        var decks: [StudyDeck] = []
        var watches: [PageWatch] = []
    }
    @Published var section = Section.memory
    @Published var visits: [MemoryVisit] = []
    @Published var library = Library()
    @Published var message = ""
    @Published var checking: UUID?
    @Published var selectedDeck: UUID?
    var source: () -> WKWebView? = { nil }
    var open: (URL) -> Void = { _ in }
    var badge: (Int) -> Void = { _ in }
    private var panel: NSWindow?
    private var timer: Timer?
    private var deadline: DispatchWorkItem?
    private var queue: [UUID] = []
    private var browser: WKWebView?
    private var pending: PageWatch?
    private var storageAvailable = true
    private let file = FlowStore.applicationSupportURL?.deletingLastPathComponent().appendingPathComponent("intelligence-v1.json")

    func start() {
        if let file, FileManager.default.fileExists(atPath: file.path) {
            do { library = try JSONDecoder().decode(Library.self, from: Data(contentsOf: file)) }
            catch { storageAvailable = false }
        }
        updateBadge()
        timer = Timer.scheduledTimer(withTimeInterval: 900, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.checkAll() }
        }
        checkAll()
    }

    func show(_ section: Section) {
        self.section = section
        message = storageAvailable ? "" : "Couldn’t read the saved library. Changes will only last this session."
        if panel == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: IntelligenceView(model: self)))
            window.title = "Vaeltrio Intelligence"
            window.styleMask.insert(.resizable)
            window.setContentSize(NSSize(width: 720, height: 540))
            window.center()
            window.isReleasedWhenClosed = false
            panel = window
        }
        panel?.makeKeyAndOrderFront(nil)
    }

    private func updateBadge() { badge(library.watches.filter(\.changed).count) }

    func save() {
        updateBadge()
        guard storageAvailable, let file else { message = "Storage unavailable. Changes are temporary."; return }
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(library).write(to: file, options: .atomic)
        } catch { message = "Couldn’t save your changes to disk." }
    }

    func capture(_ mode: Section) {
        guard let view = source(), let url = view.url, ["http","https"].contains(url.scheme ?? ""),
              url.host != nil, url.user == nil, url.password == nil else {
            message = "Open a website in the browser first."
            return
        }
        let script = mode == .study ? Self.article : Self.selection
        let title = String((view.title ?? url.host ?? "Page").prefix(120))
        view.evaluateJavaScript(script, in: nil, in: .defaultClient) { [weak self, weak view] result in
            guard let self, let view, self.source() === view, view.url == url else { return }
            if mode == .study {
                guard case .success(let value) = result, let text = value as? String,
                      !text.isEmpty else { self.message = "Select an article passage first."; return }
                let cards = StudyDeck.makeCards(text)
                guard !cards.isEmpty else { self.message = "Choose a longer passage with complete sentences."; return }
                let deck = StudyDeck(title: title, url: url, cards: cards)
                self.library.decks.insert(deck, at: 0)
                self.selectedDeck = deck.id
                self.message = ""
                self.save()
            } else {
                guard case .success(let value) = result, let pair = value as? [String], pair.count == 2 else {
                    self.message = "Highlight a short price, headline or status on the page, then try again."
                    return
                }
                guard self.checking == nil, self.pending == nil else { self.message = "Wait for the current check to finish."; return }
                guard self.library.watches.count < 30 else { self.message = "Remove a watch before adding more than 30."; return }
                guard !self.library.watches.contains(where: { $0.url == url && $0.selector == pair[0] }) else {
                    self.message = "You’re already watching that section."; return
                }
                self.pending = PageWatch(title: title, url: url, selector: pair[0], baseline: pair[1], latest: pair[1])
                self.message = "Checking that this section is available without signing in…"
                self.next()
            }
        }
    }

    func checkAll() {
        guard checking == nil else { return }
        queue = library.watches.filter { !$0.paused }.map(\.id)
        next()
    }

    private func next() {
        guard checking == nil else { return }
        var candidate = pending
        while candidate == nil && !queue.isEmpty {
            let id = queue.removeFirst()
            candidate = library.watches.first { $0.id == id && !$0.paused }
        }
        guard let watch = candidate else { return }
        checking = watch.id
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.defaultWebpagePreferences.allowsContentJavaScript = false
        config.mediaTypesRequiringUserActionForPlayback = .all
        ContentBlocker.shared.install(in: config)
        let web = WKWebView(frame: NSRect(x: 0, y: 0, width: 1100, height: 800), configuration: config)
        browser = web
        web.navigationDelegate = self
        let timeout = DispatchWorkItem { [weak self, weak web] in
            guard let self, let web, self.browser === web else { return }
            self.finish(nil)
        }
        deadline = timeout
        DispatchQueue.main.asyncAfter(deadline: .now() + 25, execute: timeout)
        web.load(URLRequest(url: watch.url, cachePolicy: .reloadIgnoringLocalCacheData))
    }

    private var active: PageWatch? { pending ?? library.watches.first { $0.id == checking } }

    func webView(_ web: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard web === browser, let url = action.request.url, let expected = active?.url,
              action.targetFrame?.isMainFrame == true, url.host == expected.host,
              url.scheme == expected.scheme, url.port == expected.port, !action.shouldPerformDownload else {
            decisionHandler(.cancel)
            return
        }
        decisionHandler(.allow)
    }

    func webView(_ web: WKWebView, didFinish navigation: WKNavigation!) {
        guard web === browser, let watch = active else { return }
        web.callAsyncJavaScript(#"return document.querySelector(selector)?.innerText?.trim().replace(/\s+/g,' ') || ''"#,
                                arguments: ["selector": watch.selector], in: nil, in: .defaultClient) { [weak self, weak web] result in
            guard let self, let web, self.browser === web else { return }
            if case .success(let value) = result, let text = value as? String, (1...500).contains(text.count) {
                self.finish(text)
            } else { self.finish(nil) }
        }
    }

    func webView(_ web: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        if web === browser { finish(nil) }
    }
    func webView(_ web: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        if web === browser { finish(nil) }
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        if webView === browser { finish(nil) }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        queue.removeAll()
        checking = nil
        pending = nil
        releaseBrowser()
    }

    private func releaseBrowser() {
        deadline?.cancel()
        deadline = nil
        browser?.navigationDelegate = nil
        browser?.stopLoading()
        browser = nil
    }

    private func finish(_ text: String?) {
        releaseBrowser()
        if var draft = pending {
            pending = nil
            if text == draft.baseline {
                draft.checked = Date()
                library.watches.insert(draft, at: 0)
                message = "Watching this section every 15 minutes while Vaeltrio is open."
            } else { message = "Couldn’t match that text in a signed-out preview. Try a public, static page." }
        } else if let index = library.watches.firstIndex(where: { $0.id == checking && !$0.paused }) {
            library.watches[index].checked = Date()
            library.watches[index].failed = text == nil
            if let text { library.watches[index].latest = text }
        }
        checking = nil
        save()
        next()
    }

    static let article = #"""
    (() => {
      const picked = getSelection()?.toString().trim();
      const root = document.querySelector('article,main,[role=main]') || document.body;
      return (picked || [...root.querySelectorAll('p,blockquote')].filter(e => e.getClientRects().length)
        .slice(0,120).map(e => e.innerText).join('\n')).slice(0,30000);
    })()
    """#
    static let selection = #"""
    (() => {
      const s = getSelection();
      if (!s || s.isCollapsed || !s.toString().trim()) return null;
      let e = s.getRangeAt(0).commonAncestorContainer;
      if (e.nodeType !== 1) e = e.parentElement;
      if (!e || e.closest('form,input,textarea,[contenteditable]')) return null;
      const text = e.innerText?.trim().replace(/\s+/g,' ');
      if (!text || text.length > 500) return null;
      const parts = [];
      while (e && e !== document.body) {
        if (e.id && document.getElementById(e.id) === e) { parts.unshift('#'+CSS.escape(e.id)); break; }
        const tag = e.localName;
        const peers = [...e.parentElement.children].filter(p => p.localName === tag);
        parts.unshift(tag+':nth-of-type('+(peers.indexOf(e)+1)+')');
        e = e.parentElement;
      }
      return [parts.join(' > '),text];
    })()
    """#
}

private struct IntelligenceView: View {
    @ObservedObject var model: Intelligence
    @LocalState private var query = ""
    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            Picker("View", selection: $model.section) {
                ForEach(Intelligence.Section.allCases, id: \.self) { section in Text(section.rawValue).tag(section) }
            }.labelsHidden().pickerStyle(.segmented).controlSize(.large)
            if !model.message.isEmpty { Text(model.message).foregroundStyle(.secondary) }
            switch model.section {
            case .memory: memory
            case .study: study
            case .watches: watches
            }
            Spacer(minLength: 0)
        }
        .padding(22).frame(minWidth: 600, minHeight: 440, alignment: .topLeading)
        .background(LinearGradient(colors: [.indigo.opacity(0.09), .clear], startPoint: .topLeading, endPoint: .bottomTrailing))
        .tint(.indigo)
        .onChange(of: model.section) { _ in model.message = "" }
    }

    private var memory: some View {
        let results = model.visits.filter { $0.matches(query) }
        return VStack(alignment: .leading, spacing: 12) {
            TextField("Try “purple website last Tuesday” or a title or domain", text: $query)
                .textFieldStyle(.roundedBorder).controlSize(.large)
            Text("\(results.count) recent pages  ·  Last visit per address").foregroundStyle(.secondary)
            if results.isEmpty { Text("No matches yet. Try fewer words or a different day.").padding() }
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(results) { visit in
                        Button { model.open(visit.url) } label: {
                            HStack(spacing: 12) {
                                RoundedRectangle(cornerRadius: 5).fill(swatch(visit.color)).frame(width: 8, height: 36)
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(visit.title).font(.headline).lineLimit(1)
                                    Text(visit.url.host ?? "").foregroundStyle(.secondary)
                                }
                                Spacer()
                                Text(visit.date.formatted(date: .abbreviated, time: .shortened)).foregroundStyle(.secondary)
                                Image(systemName: "arrow.up.right")
                            }.padding(12).background(.background, in: RoundedRectangle(cornerRadius: 12))
                        }.buttonStyle(.plain).help(visit.url.absoluteString)
                    }
                }
            }
        }
    }

    private func swatch(_ name: String?) -> Color {
        let colors: [String: Color] = ["red": .red,"orange": .orange,"yellow": .yellow,"green": .green,"blue": .blue,"purple": .purple,"pink": .pink,"black": .black,"white": .white]
        return colors[name ?? ""] ?? .gray
    }

    private var study: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button("Make cards from selection or article") { model.capture(.study) }.buttonStyle(.borderedProminent)
                Spacer()
                if !model.library.decks.isEmpty {
                    Picker("Deck", selection: Binding(get: { model.selectedDeck ?? model.library.decks.first?.id },
                                                      set: { model.selectedDeck = $0 })) {
                        ForEach(model.library.decks) { deck in Text(deck.title).tag(Optional(deck.id)) }
                    }.frame(maxWidth: 280)
                }
            }
            if let deck = model.library.decks.first(where: { $0.id == model.selectedDeck }) ?? model.library.decks.first {
                QuizView(model: model, deck: deck).id(deck.id)
            } else {
                Text("Open an article or highlight a passage. Vaeltrio hides words from the original sentences so you can practice recalling them. Cards and notes stay on this Mac.")
                    .foregroundStyle(.secondary).padding(.vertical)
            }
        }
    }

    private var watches: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Button("Watch selected text") { model.capture(.watches) }.buttonStyle(.borderedProminent)
                Spacer()
                if model.checking != nil { ProgressView().controlSize(.small) }
                Button("Check all") { model.checkAll() }.disabled(model.checking != nil || model.library.watches.isEmpty)
            }
            Text("Highlight a short section on a public page. Checks run signed out, without page scripts, every 15 minutes while the app is open.").foregroundStyle(.secondary)
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(model.library.watches) { watch in
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Button(watch.title) { model.open(watch.url) }.buttonStyle(.link).lineLimit(1)
                                Spacer()
                                if watch.changed { Label("Changed", systemImage: "bell.fill").foregroundStyle(.orange) }
                            }
                            if watch.changed { Text(watch.baseline).strikethrough().foregroundStyle(.secondary) }
                            Text(watch.latest).textSelection(.enabled)
                            HStack {
                                Text(status(watch)).font(.caption).foregroundStyle(.secondary)
                                Spacer()
                                if watch.changed { Button("Mark seen") { update(watch.id) { $0.baseline = $0.latest } } }
                                Button(watch.paused ? "Resume" : "Pause") { update(watch.id) { $0.paused.toggle() } }
                                Button("Remove") { model.library.watches.removeAll { $0.id == watch.id }; model.save() }
                            }
                        }.padding(14).background(.background, in: RoundedRectangle(cornerRadius: 12))
                    }
                }
            }
        }
    }

    private func status(_ watch: PageWatch) -> String {
        if watch.paused { return "Paused" }
        if model.checking == watch.id { return "Checking…" }
        if watch.failed { return "Check failed · last known text" }
        return watch.checked.map { "Checked " + $0.formatted(date: .abbreviated, time: .shortened) } ?? "Waiting"
    }

    private func update(_ id: UUID, _ change: (inout PageWatch) -> Void) {
        guard let index = model.library.watches.firstIndex(where: { $0.id == id }) else { return }
        change(&model.library.watches[index])
        model.save()
    }
}

private struct QuizView: View {
    @ObservedObject var model: Intelligence
    let deck: StudyDeck
    @LocalState private var index = 0
    @LocalState private var answer = ""
    @LocalState private var revealed = false
    @LocalState private var score = 0
    @LocalState private var deleting = false
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Button(deck.url.host ?? "Source") { model.open(deck.url) }.buttonStyle(.link)
                    Spacer()
                    Text("\(score) correct · \(deck.cards.count) cards").foregroundStyle(.secondary)
                    Button("Delete deck") { deleting = true }
                        .confirmationDialog("Delete cards and notes?", isPresented: $deleting) {
                            Button("Delete", role: .destructive) {
                                model.library.decks.removeAll { $0.id == deck.id }
                                model.selectedDeck = model.library.decks.first?.id
                                model.save()
                            }
                        }
                }
                ProgressView(value: Double(index), total: Double(max(1, deck.cards.count)))
                if index < deck.cards.count {
                    let card = deck.cards[index]
                    Text(card.prompt).font(.title3).lineSpacing(5).textSelection(.enabled)
                    HStack {
                        TextField("Missing word", text: $answer).textFieldStyle(.roundedBorder).disabled(revealed)
                            .onSubmit { if !revealed { grade(card) } }
                        if revealed {
                            Button("Next") { index += 1; answer = ""; revealed = false }
                        } else { Button(answer.isEmpty ? "Reveal" : "Check") { grade(card) } }
                    }
                    if revealed { Text((correct(card) ? "Correct · " : "Answer · ") + card.answer).bold() }
                } else {
                    Button("Practice again") { index = 0; score = 0 }
                }
                Divider()
                Text("Research notes").font(.headline)
                TextEditor(text: Binding(get: { deck.note }, set: { note in
                    guard let i = model.library.decks.firstIndex(where: { $0.id == deck.id }) else { return }
                    model.library.decks[i].note = note
                    model.save()
                })).frame(minHeight: 90).font(.body)
            }.padding(16).background(.background, in: RoundedRectangle(cornerRadius: 14))
        }
    }

    private func correct(_ card: StudyDeck.Card) -> Bool {
        answer.trimmingCharacters(in: .whitespacesAndNewlines).caseInsensitiveCompare(card.answer) == .orderedSame
    }

    private func grade(_ card: StudyDeck.Card) {
        if correct(card) { score += 1 }
        revealed = true
    }
}
