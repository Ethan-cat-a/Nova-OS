import SwiftUI
import WebKit

@MainActor
final class CaelvyrSidebar: NSView, ObservableObject {
    var currentPage: () -> WKWebView? = { nil }
    var closePanel: () -> Void = {}
    @Published var question = ""
    @Published var excerpt = ""
    @Published var source = ""
    @Published var answer = ""
    @Published var warning = ""
    @Published var busy = false
    private var pending: Task<Void, Never>?
    private let client = CaelvyrClient()
    private var generation = UUID()
    private var pageURL: URL?

    override init(frame: NSRect) {
        super.init(frame: frame)
        translatesAutoresizingMaskIntoConstraints = false
        isHidden = true
    }
    required init?(coder: NSCoder) { fatalError() }

    func preparePanel() {
        if subviews.isEmpty {
            let host = NSHostingView(rootView: AssistantPanel(model: self))
            host.sizingOptions = []
            host.translatesAutoresizingMaskIntoConstraints = false
            addSubview(host)
            NSLayoutConstraint.activate([
                host.topAnchor.constraint(equalTo: topAnchor),
                host.bottomAnchor.constraint(equalTo: bottomAnchor),
                host.leadingAnchor.constraint(equalTo: leadingAnchor),
                host.widthAnchor.constraint(equalToConstant: 318)
            ])
        }
    }

    func reset() {
        pending?.cancel()
        generation = UUID()
        busy = false
        question = ""
        excerpt = ""
        source = ""
        pageURL = nil
        answer = ""
        warning = ""
    }

    func capture(selection: Bool) {
        reset()
        guard let view = currentPage(), let url = view.url, ["https", "http"].contains(url.scheme),
              view.configuration.websiteDataStore.isPersistent, !view.isLoading else {
            warning = "Open a regular webpage and wait for it to finish loading."
            return
        }
        let id = generation
        let script = selection ? "window.getSelection()?.toString().slice(0, 12000)" :
            "(document.querySelector('article') || document.querySelector('main') || document.body)?.innerText.slice(0, 12000)"
        view.evaluateJavaScript(script, in: nil, in: .defaultClient) { [weak self, weak view] result in
            guard let self, self.generation == id, self.currentPage() === view, view?.url == url else { return }
            guard case let .success(value) = result, let raw = value as? String,
                  !raw.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                self.warning = selection ? "Highlight text on the page, then press ⇧⌘J." : "No readable text found. Try selecting a passage."
                return
            }
            self.pageURL = url
            self.source = url.host ?? "Page"
            self.excerpt = raw
            self.question = selection ? "Explain this passage in simple terms." : "Summarize the key points in this excerpt."
        }
    }

    func send() {
        let prompt = question.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !busy, !prompt.isEmpty else { return }
        if let pageURL, currentPage()?.url != pageURL {
            reset()
            warning = "The page changed. Select the text again."
            return
        }
        generation = UUID()
        busy = true
        warning = ""
        answer = ""
        pending = Task { [excerpt, generation] in
            defer { if self.generation == generation { busy = false } }
            do {
                let reply = try await client.ask(question: prompt, excerpt: excerpt)
                if self.generation == generation { answer = reply }
            } catch {
                if self.generation == generation { warning = error.localizedDescription }
            }
        }
    }
}

private struct AssistantPanel: View {
    @ObservedObject var model: CaelvyrSidebar
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Image(systemName: "sparkles").foregroundStyle(.indigo)
                Text("Caelvyr").font(.title2.bold())
                Spacer()
                Button("Clear") { model.reset() }
                Button(action: model.closePanel) { Image(systemName: "xmark") }.help("Close Caelvyr")
            }.buttonStyle(.plain)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Work with this page").font(.headline)
                    HStack {
                        Button("Summarize") { model.capture(selection: false) }
                        Button("Lens · Selection") { model.capture(selection: true) }.help("Explain selected text · ⇧⌘J")
                    }.disabled(model.busy)
                    if !model.source.isEmpty {
                        Text(model.source).bold().lineLimit(1)
                        Text("Review or edit the excerpt · first 12,000 characters").font(.caption).foregroundStyle(.secondary)
                        TextEditor(text: $model.excerpt).font(.body).frame(height: 108)
                            .padding(6).background(.background, in: RoundedRectangle(cornerRadius: 8))
                            .disabled(model.busy)
                    } else {
                        Text("Ask a question, or choose a page action to preview the text before sending.").foregroundStyle(.secondary)
                    }
                    if !model.warning.isEmpty { Text(model.warning).foregroundStyle(.orange) }
                    if model.busy { ProgressView("Asking Caelvyr…").controlSize(.small) }
                    if !model.answer.isEmpty {
                        Divider()
                        Text(model.answer).textSelection(.enabled).lineSpacing(3).fixedSize(horizontal: false, vertical: true)
                    }
                }.frame(maxWidth: .infinity, alignment: .leading)
            }
            TextField("Ask Caelvyr…", text: $model.question, axis: .vertical)
                .lineLimit(1...5).textFieldStyle(.roundedBorder).disabled(model.busy)
            Text("Send shares your question and any previewed text with Caelvyr and its AI provider via OpenRouter. Each request is independent.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal: false, vertical: true)
            Button(action: { if model.busy { model.reset() } else { model.send() } }) {
                Text(model.busy ? "Cancel" : "Send").frame(maxWidth: .infinity)
            }.buttonStyle(.borderedProminent).tint(.indigo)
                .disabled(!model.busy && model.question.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        }.padding(16).background(.regularMaterial).overlay(alignment: .leading) { Divider() }
    }
}
