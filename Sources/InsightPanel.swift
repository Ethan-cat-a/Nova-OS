import SwiftUI
// The Command Line Tools SDK ships the property wrapper without the State macro plugin.
private typealias LocalState<Value> = SwiftUI.State<Value>


struct InsightPanel: View {
    @ObservedObject var model: ResearchCanvas
    let tint: Color
    var close: () -> Void
    var cite: () -> Void
    @LocalState private var filter = ""
    @LocalState private var chosen: Set<UUID> = []

    var body: some View {
        VStack(spacing:12) {
            HStack {
                Image(systemName:"highlighter").font(.title2.weight(.semibold))
                    .foregroundStyle(tint).frame(width:36,height:36)
                    .background(tint.opacity(0.12),in:RoundedRectangle(cornerRadius:11))
                VStack(alignment:.leading,spacing:2) {
                    Text("Research").font(.title3.bold())
                    Text("\(model.name) · \(model.board.highlights.count) \(model.board.highlights.count == 1 ? "highlight" : "highlights")")
                        .font(.caption).foregroundStyle(.secondary).lineLimit(1)
                }
                Spacer()
                Button(action:close) { Image(systemName:"xmark.circle.fill") }
                    .buttonStyle(.plain).foregroundStyle(.secondary).accessibilityLabel("Close research sidebar")
            }
            HStack {
                HStack(spacing:6) {
                    Image(systemName:"magnifyingglass").foregroundStyle(.secondary)
                    TextField("Find in this Space",text:$filter).textFieldStyle(.plain)
                    if !filter.isEmpty {
                        Button { filter = "" } label: { Image(systemName:"xmark.circle.fill") }
                            .buttonStyle(.plain).foregroundStyle(.secondary).accessibilityLabel("Clear search")
                    }
                }.padding(8).background(.background,in:RoundedRectangle(cornerRadius:9))
                Button("Cite…",action: cite)
            }
            let results = model.board.matching(filter)
            ScrollView {
                LazyVStack(alignment:.leading,spacing:12) {
                    if results.isEmpty {
                        VStack(spacing:10) {
                            Image(systemName:"text.quote").font(.largeTitle).foregroundStyle(.tint)
                            Text(filter.isEmpty ? "Keep a passage" : "No matches").font(.headline)
                            Text(filter.isEmpty ? "Select text on a website and choose Highlight to save it in this Space." : "Try a shorter phrase.")
                                .foregroundStyle(.secondary).multilineTextAlignment(.center)
                        }.frame(maxWidth:.infinity).padding(.vertical,30)
                    }
                    ForEach(results) { source in
                        InsightCard(model:model,source:source,chosen:$chosen)
                    }
                    if filter.isEmpty || model.board.notes.localizedStandardContains(filter) {
                        Label("Space notes",systemImage:"square.and.pencil").font(.headline).padding(.top,6)
                        TextEditor(text:$model.board.notes).frame(minHeight:85).padding(6)
                            .background(.background,in:RoundedRectangle(cornerRadius:8))
                    }
                }.padding(.trailing,5)
            }
            if !model.status.isEmpty { Text(model.status).font(.caption).fixedSize(horizontal:false,vertical:true) }
            Divider()
            HStack {
                Button { model.show() } label: { Label("Canvas",systemImage:"books.vertical") }
                Spacer()
                Button(chosen.isEmpty ? "Quiz Me…" : "Quiz Me (\(chosen.count))…") {
                    if let draft = model.board.quiz(chosen) { model.share(.ask,draft) }
                }.buttonStyle(.borderedProminent).disabled(chosen.isEmpty)
            }
            Text("Choose up to 8 highlights. Review before sharing with Caelvyr.")
                .font(.caption).foregroundStyle(.secondary).fixedSize(horizontal:false,vertical:true)
        }.padding(14).tint(tint)
            .background(LinearGradient(colors:[tint.opacity(0.08),.clear], startPoint:.top,endPoint:.center))
            .background(Color(nsColor:.windowBackgroundColor))
            .overlay(alignment:.leading) { Divider() }
            .onChange(of:model.board.highlights.map(\.id)) { ids in chosen.formIntersection(ids) }
    }
}

private struct InsightCard: View {
    @ObservedObject var model: ResearchCanvas
    let source: ResearchBoard.Source
    @Binding var chosen: Set<UUID>
    @LocalState private var expanded = false

    private var note: Binding<String> {
        Binding(get: {
            model.board.highlights.first(where: { $0.id == source.id })?.note ??
                model.board.sources.first(where: { $0.id == source.id })?.note ?? source.note
        }, set: { text in
            if let i = model.board.highlights.firstIndex(where: { $0.id == source.id }) {
                model.board.highlights[i].note = text
            } else if let i = model.board.sources.firstIndex(where: { $0.id == source.id }) {
                model.board.sources[i].note = text
            }
        })
    }

    var body: some View {
        VStack(alignment:.leading,spacing:8) {
            HStack {
                if source.anchor != nil {
                    Toggle("Include in quiz",isOn:Binding(get: { chosen.contains(source.id) }, set: { on in
                        if on { chosen.insert(source.id) } else { chosen.remove(source.id) }
                    })).labelsHidden().toggleStyle(.checkbox).accessibilityLabel("Include in quiz")
                        .disabled(chosen.count >= 8 && !chosen.contains(source.id))
                }
                Text(URL(string:source.address)?.host ?? "Source").font(.caption).foregroundStyle(.secondary).lineLimit(1)
                Spacer()
                Button {
                    if source.anchor != nil { model.removeHighlight(source) } else { model.remove(source.id) }
                } label: { Image(systemName:"trash") }.buttonStyle(.borderless).accessibilityLabel("Remove passage")
            }
            Button { model.jump(source) } label: {
                Label(source.title,systemImage:"arrow.up.right").lineLimit(2).multilineTextAlignment(.leading)
            }.buttonStyle(.link).help("Open source")
            Text(source.excerpt).lineLimit(expanded ? nil : 6).lineSpacing(2).textSelection(.enabled)
                .padding(.leading,9).overlay(alignment:.leading) {
                    Capsule().fill(Color(nsColor:SpaceHome.tint(source.anchor?.color ?? 5))).frame(width:3)
                }
            if source.excerpt.count > 150 || source.excerpt.contains("\n") {
                Button(expanded ? "Show less" : "Full passage") { expanded.toggle() }.buttonStyle(.link)
            }
            if let anchor = source.anchor {
                HStack(spacing:9) {
                    ForEach(SpaceHome.accents.indices,id:\.self) { index in
                        Button {
                            guard let i = model.board.highlights.firstIndex(where: { $0.id == source.id }) else { return }
                            model.board.highlights[i].anchor?.color = index
                            model.refreshMarks(source.address)
                        } label: {
                            Circle().fill(Color(nsColor:SpaceHome.tint(index))).frame(width:17,height:17)
                                .overlay { if anchor.color == index { Image(systemName:"checkmark").font(.caption2.bold()).foregroundStyle(.white) } }
                        }.buttonStyle(.plain).accessibilityLabel(["Violet","Blue","Jade","Ember","Rose","Graphite"][index])
                    }
                }
            }
            TextField("Add a note",text:note,axis:.vertical).textFieldStyle(.roundedBorder)
        }.padding(12).background(.background,in:RoundedRectangle(cornerRadius:12))
            .overlay { RoundedRectangle(cornerRadius:12).strokeBorder(.primary.opacity(0.07)) }
    }
}

@MainActor
final class CitationEditor: ObservableObject {
    @Published var citation: WebCitation
    @Published var style = WebCitation.Style.apa
    init(_ citation: WebCitation) { self.citation = citation }

    func present() {
        let dialog = NSAlert()
        dialog.messageText = "Cite this page"
        dialog.informativeText = "Check the author, name order, date and link. Query parameters and fragments were removed."
        let host = NSHostingView(rootView:CitationForm(editor:self))
        host.frame = NSRect(x:0,y:0,width:430,height:320)
        dialog.accessoryView = host
        dialog.addButton(withTitle:"Copy Citation")
        dialog.addButton(withTitle:"Cancel")
        if dialog.runModal() == .alertFirstButtonReturn {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(citation.formatted(style),forType:.string)
        }
    }
}

private struct CitationForm: View {
    @ObservedObject var editor: CitationEditor
    var body: some View {
        VStack(alignment:.leading,spacing:10) {
            Picker("Style",selection:$editor.style) {
                ForEach(WebCitation.Style.allCases,id:\.self) { Text($0.rawValue) }
            }.pickerStyle(.segmented)
            Grid(alignment:.leading,verticalSpacing:8) {
                GridRow { Text("Author"); TextField("Author or organization",text:$editor.citation.author) }
                GridRow { Text("Page"); TextField("Title",text:$editor.citation.title) }
                GridRow { Text("Site"); TextField("Website",text:$editor.citation.site) }
                GridRow { Text("Year"); TextField("Year if known",text:$editor.citation.year) }
                GridRow { Text("URL"); TextField("Web address",text:$editor.citation.address) }
            }
            Divider()
            ScrollView { Text(editor.citation.formatted(editor.style)).textSelection(.enabled).frame(maxWidth:.infinity,alignment:.leading) }
        }.padding(6)
    }
}
