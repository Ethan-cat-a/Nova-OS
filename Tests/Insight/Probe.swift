
extension AppDelegate {
    func verifyInsight() async throws {
        let directory = URL(fileURLWithPath:CommandLine.arguments[1])
        continuity.directory = directory
        continuityEnabled = false
        configureMenu()
        createWindow()
        let address = "https://sample.example/path"
        let entry = SessionEntry(kind:.website,value:address)
        let tab = createTab(entry:entry,select:false,loadImmediately:false)
        attachWebView(to:tab)
        tab.hasLoaded = true
        tab.webView.navigationDelegate = nil
        selectTab(tab)
        let view = tab.webView as! InsightWebView
        let html = """
        <meta name="author" content="A. Smith"><meta property="article:published_time" content="2025-06-01">
        <title>Leaves</title><p>First: chlorophyll absorbs light.</p><div style="height:1500px"></div>
        <p>Second: <b id="quote">chlorophyll absorbs light</b> here.</p>
        <div hidden>HIDDEN</div><span style="display:none">PRIVATE</span><div contenteditable id="draft">PRIVATE</div>
        """
        func load() async throws {
            view.loadHTMLString(html,baseURL:URL(string:address))
            for _ in 0..<120 {
                try await Task.sleep(nanoseconds:25_000_000)
                if !view.isLoading { break }
            }
            precondition(!view.isLoading && view.url?.absoluteString == address)
        }
        func js(_ script:String) async throws -> Any? {
            try await view.evaluateJavaScript(script,in:nil,contentWorld:.defaultClient)
        }
        try await load()
        window.contentView?.layoutSubtreeIfNeeded()
        let metadata = try await js(InsightWeb.metadata) as! [String:String]
        precondition(metadata["author"] == "A. Smith" && metadata["year"] == "2025")
        _ = try await js("getSelection().selectAllChildren(document.querySelector('#draft'));true")
        let blocked = try await js(InsightWeb.capture)
        precondition(blocked is NSNull || blocked == nil)
        _ = try await js("getSelection().selectAllChildren(document.querySelector('#quote'));true")
        view.tools([0.5,0.25,0.3])
        guard let bar = view.subviews.compactMap({ $0 as? NSStackView }).last else { fatalError("No toolbar") }
        precondition(bar.frame.width > 120 && bar.frame.height > 12)
        let buttons = bar.arrangedSubviews.compactMap { $0 as? NSButton }
        precondition(buttons.count == 4)
        buttons[0].performClick(nil)
        for _ in 0..<80 {
            try await Task.sleep(nanoseconds:25_000_000)
            if researchHost != nil { break }
        }
        let model = research()
        precondition(researchHost != nil && model.board.highlights.count == 1)
        let passage = model.board.highlights[0]
        precondition(passage.excerpt == "chlorophyll absorbs light" && passage.anchor!.before.contains("Second"))
        precondition(!passage.anchor!.after.contains("PRIVATE") && !passage.anchor!.after.contains("HIDDEN"))
        model.board.highlights[0].note = "Photosynthesis 🌿"
        model.board.highlights[0].anchor?.color = 2
        precondition(model.flush())
        let restored = ResearchCanvas(name:"Reopen",file:model.file)
        precondition(restored.board == model.board && restored.board.markdown.contains("Photosynthesis"))
        precondition(!model.board.saveHighlight(passage))
        let quiz = model.board.quiz([passage.id])!
        precondition(quiz.contains(passage.excerpt) && !quiz.contains("Photosynthesis") && !quiz.contains(address))
        precondition(model.board.quiz([]) == nil)
        let old = try JSONDecoder().decode(ResearchBoard.self,from:Data(#"{"notes":"Old note","sources":[]}"#.utf8))
        precondition(old.highlights.isEmpty && old.notes == "Old note")
        print("PASS capture, toolbar, metadata, editors, local storage, legacy notes, quiz, export")
        window.contentView?.layoutSubtreeIfNeeded()
        precondition(researchHost!.bounds.width == 318 && contentHost.bounds.width > 400)
        if let path = ProcessInfo.processInfo.environment["INSIGHT_PREVIEW"], let host = researchHost,
           let rep = host.bitmapImageRepForCachingDisplay(in:host.bounds) {
            host.cacheDisplay(in:host.bounds,to:rep)
            try rep.representation(using:.png,properties:[:])?.write(to:URL(fileURLWithPath:path))
        }
        toggleFocusMode()
        precondition(researchHost!.isHidden)
        toggleFocusMode()
        toggleAssistant()
        precondition(researchHost == nil && !assistant.isHidden)
        openResearch()
        precondition(assistant.isHidden && researchHost != nil)
        try await load()
        paintHighlights(tab)
        let count = try await js("CSS.highlights.get('vaeltrio-mark-2')?.size || 0") as? Int
        precondition(count == 1,"Missing highlight")
        let results = orbitItems(matching:"recall photosynthesis")
        precondition(results.first?.symbol == "highlighter" && orbitItems(matching:"chlorophyll").first?.symbol == "highlighter")
        results.first?.perform()
        let jumped = try await js("getSelection().anchorNode.parentElement.id === 'quote' && scrollY > 0") as? Bool
        precondition(jumped == true,"Failed to select correct occurrence")
        _ = try await js("document.querySelector('#quote').parentElement.firstChild.data='Changed: ';true")
        let painted = try await view.callAsyncJavaScript(InsightWeb.paint,arguments:["expected":address,"target":passage.id.uuidString,"items":InsightWeb.payload([passage]),"colors":SpaceHome.accents],in:nil,contentWorld:.defaultClient)
        precondition(painted as? Bool == false)
        print("PASS sidebar layout, Focus, assistant, WebKit repaint, search, repeated passage, ambiguous match")
        let citation = WebCitation(author:"Smith, A.",title:"Leaves",site:"Plant Science",year:"2025",address:address)
        precondition(citation.formatted(.apa) == "Smith, A. (2025). Leaves. Plant Science. " + address)
        precondition(citation.formatted(.mla).contains("“Leaves.”") && citation.formatted(.harvard).contains("Smith, A. (2025)"))
        let duplicate = createTab(entry:entry,select:false,loadImmediately:false)
        let pinned = createTab(entry:entry,select:false,loadImmediately:false,pinned:true)
        let idle = createTab(entry:.init(kind:.website,value:address+"?a"),select:false,loadImmediately:false)
        idle.idleSince = Date().addingTimeInterval(-4000)
        let options = cleanupSuggestions()
        precondition(options.count == 2 && options.first?.id == duplicate.id && options.last?.id == idle.id)
        precondition(!options.contains { $0.id == pinned.id || $0.id == tab.id })
        let allowed = await canClean(options[0])
        precondition(allowed)
        duplicate.isPinned = true
        let prohibited = await canClean(options[0])
        precondition(!prohibited)
        attachWebView(to:duplicate); duplicate.hasLoaded = true; selectTab(duplicate)
        let edited = cleanupSuggestions().first(where:{ $0.id == tab.id })!
        let formAllowed = await canClean(edited)
        precondition(!formAllowed)
        let draft = createTab()
        let blank = createTab()
        for _ in 0..<120 {
            try await Task.sleep(nanoseconds:25_000_000)
            if !draft.webView.isLoading && !blank.webView.isLoading && draft.webView.title != nil && blank.webView.title != nil { break }
        }
        _ = try await draft.webView.evaluateJavaScript("document.getElementById('query').value = 'unfinished'")
        selectTab(tab)
        sleepBackground()
        for _ in 0..<80 {
            try await Task.sleep(nanoseconds:25_000_000)
            if blank.loadedView == nil { break }
        }
        precondition(blank.loadedView == nil && !blank.hasLoaded && draft.loadedView != nil)
        selectTab(blank)
        precondition(blank.loadedView != nil && blank.hasLoaded)
        print("PASS idle empty dashboard release, draft protection and reload")
        let other = FlowSpaceState(name:"Different")
        flowState.spaces.append(other)
        switchToSpace(other.id)
        precondition(researchHost == nil && research().board.highlights.isEmpty && researchResults("chlorophyll").isEmpty)
        print("PASS citation formats, duplicate preview, pinned and form protection, Space isolation")
    }
}
@main @MainActor struct InsightTest {
    static func main() async throws {
        NSApplication.shared.setActivationPolicy(.prohibited)
        try await AppDelegate().verifyInsight()
    }
}
