import WebKit

/// Everything except the native controls runs in WebKit's isolated client world.
/// Selection events send only coordinates. Text is read on an explicit action.
enum InsightWeb {
    static let channel = "vaeltrioSelection"
    static let tracker = WKUserScript(source: #"""
    (() => {
      if (!/^https?:$/.test(location.protocol)) return;
      let shown = false;
      const send = r => webkit.messageHandlers.vaeltrioSelection.postMessage(r);
      function hide() { if (shown) { shown = false; send([]); } }
      for (const type of ['scroll','mousedown','resize','pagehide','selectionchange'])
        addEventListener(type, hide, true);
      addEventListener('mouseup', event => {
        if (!event.isTrusted || event.button !== 0) return;
        requestAnimationFrame(() => {
          const s = getSelection();
          if (!s?.rangeCount || s.isCollapsed || document.designMode === 'on' ||
              document.activeElement?.matches('textarea,input,[contenteditable],[role=textbox]')) return;
          const r = s.getRangeAt(0), box = r.getBoundingClientRect();
          if (!box.width || !box.height || r.startContainer.parentElement?.closest('input,textarea,[contenteditable]')) return;
          shown = true;
          send([(box.left + box.width / 2) / innerWidth, box.top / innerHeight, box.bottom / innerHeight]);
        });
      });
    })()
    """#, injectionTime: .atDocumentEnd, forMainFrameOnly: true, in: .defaultClient)

    static let metadata = #"""
    (() => {
      const get = selector => document.querySelector(selector)?.content?.trim().slice(0,240) || '';
      const year = get('meta[property="article:published_time"],meta[name="date"],meta[name="citation_publication_date"]')
        || document.querySelector('time[datetime]')?.dateTime || '';
      return {author:get('meta[name="author"],meta[name="citation_author"]'),
              site:get('meta[property="og:site_name"]'), title:get('meta[property="og:title"]'),
              year:year.match(/^\d{4}/)?.[0] || ''};
    })()
    """#

    // Index visible document text once per operation. Do not rewrite site HTML or
    // include text from editors, embedded documents, hidden fields or scripts.
    private static let index = #"""
    if (!document.body || document.designMode === 'on') return null;
    const skip = 'input,textarea,select,option,[contenteditable],[role=textbox],[hidden],[aria-hidden=true],script,style,noscript,iframe,template';
    const walker = document.createTreeWalker(document.body, NodeFilter.SHOW_TEXT);
    const nodes = [], parts = [];
    let length = 0, scanned = 0, n;
    const visibility = new WeakMap();
    function visible(el) {
      if (!el) return true;
      if (visibility.has(el)) return visibility.get(el);
      const style = getComputedStyle(el);
      const ok = !el.matches(skip) && style.display !== 'none' && style.visibility !== 'hidden'
        && style.opacity !== '0' && visible(el.parentElement);
      visibility.set(el,ok);
      return ok;
    }
    while ((n = walker.nextNode()) && length < 1500000 && ++scanned < 40000) {
      if (!n.length || !visible(n.parentElement)) continue;
      if (length+n.length > 1500000) break;
      nodes.push({node:n, start:length});
      parts.push(n.data);
      length += n.length;
    }
    const text = parts.join('');
    function locate(quote, before, after) {
      let first = -1, exact = -1, count = 0;
      for (let i = text.indexOf(quote); i !== -1; i = text.indexOf(quote, i+1)) {
        if (++count > 1000) return -1;
        if (first < 0) first = i;
        if (text.slice(Math.max(0,i-before.length),i) === before &&
            text.slice(i+quote.length,i+quote.length+after.length) === after) {
          if (exact >= 0) return -1;
          exact = i;
        }
      }
      return count === 1 ? first : exact;
    }
    """#

    static let capture = "(() => {\n" + index + #"""
    const s = getSelection();
    if (!s?.rangeCount || s.isCollapsed || document.activeElement?.matches('textarea,input,[contenteditable],[role=textbox]')) return null;
    const r = s.getRangeAt(0);
    if (r.toString().length > 2500 || r.cloneContents().querySelector(skip)) return null;
    const start = nodes.find(p => r.intersectsNode(p.node));
    if (!start) return null;
    const raw = r.toString(), quote = raw.trim();
    if (!quote) return null;
    const pos = start.start + (start.node === r.startContainer ? r.startOffset : 0) + raw.indexOf(quote);
    if (text.slice(pos,pos+quote.length) !== quote) return null;
    const before = text.slice(Math.max(0,pos-48),pos).replace(/^[\uDC00-\uDFFF]/, "");
    const after = text.slice(pos+quote.length,pos+quote.length+48).replace(/[\uD800-\uDBFF]$/, "");
    if (locate(quote,before,after) !== pos) return null;
    return {quote,before,after};
    })()
    """#

    static let paint = #"""
    if (location.href !== expected) return false;
    const registry = CSS.highlights;
    for (let i=0; i<colors.length; i++) registry?.delete('vaeltrio-mark-'+i);
    if (!items.length) return true;
    """# + "\n" + index + #"""
    if (registry && !globalThis.vaeltrioMarkStyle?.isConnected) {
      const style = document.createElement('style');
      style.textContent = colors.map((hex,i) =>
        '::highlight(vaeltrio-mark-'+i+'){background-color:#'+hex+'66;}').join('\n');
      document.head.append(style);
      globalThis.vaeltrioMarkStyle = style;
    }
    let found = !target;
    for (const item of items) {
      if (!item.quote) continue;
      const pos = locate(item.quote,item.before,item.after);
      if (pos < 0) continue;
      const end = pos + item.quote.length;
      const a = nodes.find(p => p.start+p.node.length > pos);
      const b = nodes.find(p => p.start+p.node.length >= end);
      if (!a || !b) continue;
      const r = new Range();
      r.setStart(a.node,pos-a.start);
      r.setEnd(b.node,end-b.start);
      if (!r.getClientRects().length || r.toString() !== item.quote) continue;
      if (registry && typeof Highlight !== 'undefined') {
        const name = 'vaeltrio-mark-'+item.color;
        if (!registry.has(name)) registry.set(name,new Highlight());
        registry.get(name).add(r);
      }
      if (target === item.id) {
        const el = a.node.parentElement;
        el.scrollIntoView({block:'center',behavior:'instant'});
        const box = r.getBoundingClientRect();
        window.scrollBy(0, box.top - innerHeight/3);
        getSelection().removeAllRanges();
        getSelection().addRange(r);
        found = true;
      }
    }
    return found;
    """#

    static func payload(_ marks: [ResearchBoard.Source]) -> [[String:Any]] {
        marks.compactMap { mark in
            guard let anchor = mark.anchor else { return nil }
            return ["id":mark.id.uuidString,"quote":mark.excerpt,"before":anchor.before,
                    "after":anchor.after,"color":anchor.color]
        }
    }
}

@MainActor
final class InsightWebView: WKWebView {
    enum Action: String, CaseIterable { case highlight = "Highlight", copy = "Copy", explain = "Explain", cite = "Cite" }
    var performAction: ((Action) -> Void)?
    private var palette: NSStackView?

    override func willOpenMenu(_ menu: NSMenu, with event: NSEvent) {
        super.willOpenMenu(menu, with: event)
        guard let url, DesktopAction.source(url) != nil, configuration.websiteDataStore.isPersistent else { return }
        menu.addItem(.separator())
        for action in [Action.highlight, .cite] {
            let item = menu.addItem(withTitle:action == .cite ? "Cite This Page…" : "Save Highlight",
                                    action:#selector(choose(_:)), keyEquivalent:"")
            item.representedObject = action.rawValue
            item.target = self
        }
    }

    @objc private func choose(_ sender: NSMenuItem) {
        if let value = sender.representedObject as? String, let action = Action(rawValue:value) { performAction?(action) }
    }

    func hideTools() { palette?.removeFromSuperview(); palette = nil }

    func tools(_ coordinates: [Double]) {
        hideTools()
        guard coordinates.count == 3, coordinates.allSatisfy(\.isFinite), bounds.width > 290 else { return }
        let bar = NSStackView()
        bar.wantsLayer = true
        bar.layer?.cornerRadius = 10
        bar.layer?.backgroundColor = NSColor(srgbRed:0.11,green:0.12,blue:0.19,alpha:0.98).cgColor
        bar.edgeInsets = NSEdgeInsets(top:6,left:10,bottom:6,right:10)
        bar.spacing = 12
        for action in Action.allCases {
            let button = NSButton(title:action.rawValue, target:self, action:#selector(clicked(_:)))
            button.isBordered = false
            button.font = .systemFont(ofSize:12,weight:.semibold)
            button.contentTintColor = action == .highlight ? .systemYellow : .white
            bar.addArrangedSubview(button)
        }
        let size = bar.fittingSize
        let x = min(bounds.width-size.width-4,max(4,coordinates[0]*bounds.width-size.width/2))
        let top = coordinates[1]*bounds.height-size.height-7
        let y = max(4,min(bounds.height-size.height-4,top > 4 ? top : coordinates[2]*bounds.height+7))
        bar.frame = NSRect(origin:NSPoint(x:x,y:isFlipped ? y : bounds.height-y-size.height),size:size)
        addSubview(bar, positioned:.above, relativeTo:nil)
        palette = bar
    }

    @objc private func clicked(_ sender: NSButton) {
        hideTools()
        if let action = Action(rawValue:sender.title) { performAction?(action) }
    }
}
