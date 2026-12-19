import AppKit
import WebKit

@main @MainActor
struct ResearchProbe {
    static func main() async throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        let dir = URL(fileURLWithPath:CommandLine.arguments[1])
        let file = dir.appendingPathComponent("canvas.json")
        let model = ResearchCanvas(name:"First",file:file)
        let web = WKWebView(frame:NSRect(x:0,y:0,width:800,height:500))
        let url = URL(string:"https://sample.example/page?q=private#private")!
        web.loadHTMLString("<article>Source body<textarea>Private</textarea></article><aside>Specific quote</aside>",baseURL:url)
        for _ in 0..<100 {
            try await Task.sleep(nanoseconds:30_000_000)
            if !web.isLoading { break }
        }
        let item = ResearchCanvas.Candidate(title:"First",url:web.url!,view:web)
        model.candidates = { [item] }
        func add() async throws {
            model.collect([item])
            for _ in 0..<100 {
                if !model.collecting { break }
                try await Task.sleep(nanoseconds:20_000_000)
            }
        }
        try await add()
        try await add()
        precondition(model.board.sources.count == 1 && model.board.sources.first?.excerpt == "Source body")
        _ = try await web.evaluateJavaScript("getSelection().selectAllChildren(document.querySelector('aside'));true")
        try await add()
        precondition(model.board.sources.count == 2 && model.board.sources.last?.excerpt == "Specific quote")
        model.board.notes = "Notes"
        model.board.sources[0].note = "Ref 1"
        precondition(model.flush())
        model.end()
        let reopened = ResearchCanvas(name:"First", file:file)
        precondition(reopened.board == model.board)
        let markdown = reopened.board.markdown
        precondition(markdown.contains("Ref 1") && markdown.contains("https://sample.example/page") && !markdown.lowercased().contains("private"))
        let other = ResearchCanvas(name:"Other", file:dir.appendingPathComponent("other.json"))
        precondition(other.board.sources.isEmpty)
        var full = ResearchBoard()
        full.notes = String(repeating:"🟢",count:5000)
        for i in 0..<12 {
            let value = String(repeating:"🔥",count:2500)
            precondition(full.add(.init(title:value,address:"https://example.org/\(i)/"+value,excerpt:value,note:value)))
        }
        precondition(full.draft(study:true).utf16.count <= 15000 && full.draft(study:false).contains("[12]"))
        precondition(!full.add(.init(title:"13",address:"https://another.example",excerpt:"overflow")))
        print("PASS source selection, deduplication, redaction, persistence, Space isolation, Markdown and draft limits")
        let ids = (0..<6).map { _ in UUID() }
        let groups = SmartGroups.suggest([
            .init(id:ids[0], title:"Black holes",host:"one.test",pinned:true),
            .init(id:ids[1], title:"First",host:"www.one.test",pinned:false),
            .init(id:ids[2], title:"Astronomy notes",host:"two.test",pinned:false),
            .init(id:ids[3], title:"Other",host:nil,pinned:false),
            .init(id:ids[4], title:"Second",host:"one.test",pinned:false),
            .init(id:ids[5], title:"Astronomy course",host:"third.test",pinned:false)
        ])
        precondition(groups.map(\.label) == ["one.test","Astronomy"])
        precondition(SmartGroups.ordered(ids,groups:groups) == [0,1,4,2,5,3].map { ids[$0] })
        let tab = FlowTabState(group:"Astronomy")
        let restored = try JSONDecoder().decode(FlowTabState.self, from: JSONEncoder().encode(tab))
        precondition(restored.group == tab.group)
        print("PASS site and topic groups, saved labels, pinned and unrelated tabs")
    }
}
