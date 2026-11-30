Warning: truncated output (original token count: 27403)
Total output lines: 2159

import AppKit
import Sparkle
import WebKit

private enum NovaOS {
    static let homeURL = URL(string: "https://nova-os-browser.vercel.app/")!
    static let appName = "Nova OS"
    static let newTabHTML = #"""
    <!doctype html>
    <html lang="en">
    <head>
      <meta charset="utf-8">
      <meta name="viewport" content="width=device-width, initial-scale=1">
      <meta name="color-scheme" content="light dark">
      <title>New Tab — Nova OS</title>
      <style>
        :root {
          color-scheme: light dark;
          font-family: -apple-system, BlinkMacSystemFont, "SF Pro Text", sans-serif;
          --background: #f7f7f9;
          --foreground: #1d1d1f;
          --secondary: #777780;
          --muted: #92929b;
          --surface: rgba(255,255,255,.82);
          --tile: rgba(255,255,255,.66);
          --border: rgba(35,35,50,.09);
          --shadow: 0 12px 42px rgba(35,35,65,.06);
          --accent: #6478d8;
        }
        @media (prefers-color-scheme: dark) {
          :root {
            --background: #17181c;
            --foreground: #f5f5f7;
            --secondary: #b0b0ba;
            --muted: #92929d;
            --surface: rgba(48,49,56,.85);
            --tile: rgba(255,255,255,.055);
            --border: rgba(255,255,255,.09);
            --shadow: 0 16px 50px rgba(0,0,0,.14);
            --accent: #a1aaf8;
          }
        }
        * { box-sizing: border-box; }
        body {
          margin: 0; min-height: 100vh; display: grid; place-items: center;
          background: var(--background); color: var(--foreground);
          padding: 46px 24px; -webkit-font-smoothing: antialiased;
        }
        main { width: min(650px,100%); text-align: center; margin-top: -4vh; }
        .mark {
          display: grid; place-items: center; width: 54px; height: 54px;
          margin: 0 auto 20px; border-radius: 17px;
          color: #fff; font-size: 27px;
          background: linear-gradient(145deg,#8da3f2,#727fdd);
          box-shadow: 0 10px 30px rgba(100,120,216,.18);
        }
        .eyebrow { margin: 0; color: var(--secondary); font-size: 11px; font-weight: 650; letter-spacing: .14em; }
        h1 { margin: 17px 0 6px; font-size: clamp(34px,5vw,46px); font-weight: 650; letter-spacing: -.055em; line-height: 1.15; }
        .subtitle { margin: 0; color: var(--secondary); font-size: 14px; }
        form {
          display: flex; align-items: center; gap: 12px; height: 55px; max-width: 620px;
          margin: 34px auto 0; padding: 0 18px; border-radius: 15px;
          background: var(--surface); border: 1px solid var(--border);
          box-shadow: var(--shadow); text-align: left;
        }
        form:focus-within { outline: 3px solid color-mix(in srgb, var(--accent) 18%, transparent); }
        .search-icon { color: var(--muted); font-size: 22px; line-height: 1; }
        input { flex: 1; min-width: 0; padding: 0; border: none; outline: none; background: transparent; color: var(--foreground); font: inherit; font-size: 15px; }
        input::placeholder { color: var(--muted); }
        .shortcut { flex: none; color: var(--muted); font-size: 11px; border: 1px solid var(--border); border-radius: 6px; padding: 4px 6px; }
        .section-heading { margin: 39px 0 16px; color: var(--secondary); font-size: 11px; font-weight: 600; text-align: left; }
        .favorites { display: grid; grid-template-columns: repeat(4,minmax(0,1fr)); gap: 14px; }
        .favorite {
          display: flex; flex-direction: column; align-items: center; gap: 10px;
          padding: 17px 8px 13px; border: 1px solid transparent; border-radius: 16px;
          text-decoration: none; color: var(--foreground); font-size: 12px;
          transition: background .16s ease,border-color .16s ease,transform .16s ease;
        }
        .favorite:hover, .favorite:focus-visible { background: var(--tile); border-color: var(--border); transform: translateY(-2px); outline: none; }
        .tile { display: grid; place-items: center; width: 58px; height: 58px; border-radius: 16px; background: var(--surface); border: 1px solid var(--border); box-shadow: 0 4px 18px rgba(0,0,0,.025); font-size: 22px; font-weight: 650; }
        .tile.nova { color: #7588e0; }.tile.youtube { color: #f04c4c; }.tile.github { color: var(--foreground); }.tile.wiki { font-family: Georgia, serif; color: var(--foreground); }
        footer { margin-top: 38px; color: var(--muted); font-size: 11px; }
        @media (max-width: 500px) { main { margin-top: 0; } .favorites { gap: 4px; } .tile { width: 50px; height: 50px; } .shortcut { display: none; } }
        @media (prefers-reduced-motion: reduce) { .favorite { transition: none; } }
      </style>
    </head>
    <body>
      <main>
        <div class="mark" aria-hidden="true"><svg viewBox="0 0 64 64" width="40" height="40" fill="none"><ellipse cx="32" cy="32" rx="27" ry="12" transform="rotate(-28 32 32)" stroke="#e2d5ff" stroke-width="3"/><path d="M32 7c3.5 17 7.5 21.5 25 25-17.5 3.5-21.5 8-25 25-3.5-17-7.5-21.5-25-25C24.5 28.5 28.5 24 32 7Z" fill="white"/><path d="M8 42c12 12 38 2 48-16" stroke="#fff" stroke-opacity=".9" stroke-width="3" stroke-linecap="round"/></svg></div>
        <p class="eyebrow">NOVA OS</p>
        <h1 id="greeting">A better place to explore.</h1>
        <p class="subtitle">Your web, thoughtfully organized.</p>
        <form id="search" role="search">
          <span class="search-icon" aria-hidden="true">⌕</span>
          <input id="query" aria-label="Search Nova or enter a website" placeholder="Search or enter a website" autofocus autocomplete="off">
          <span class="shortcut" aria-hidden="true">⌘ L</span>
        </form>
        <p class="section-heading">Favorites</p>
        <nav class="favorites" aria-label="Favorite websites">
          <a class="favorite" href="https://nova-os-browser.vercel.app/"><span class="tile nova">✦</span><span>NOVA OS</span></a>
          <a class="favorite" href="https://www.youtube.com/"><span class="tile youtube">▶</span><span>YouTube</span></a>
          <a class="favorite" href="https://github.com/"><span class="tile github">⌘</span><span>GitHub</span></a>
          <a class="favorite" href="https://en.wikipedia.org/"><span class="tile wiki">W</span><span>Wikipedia</span></a>
        </nav>
        <footer>Designed for a quieter way to browse.</footer>
      </main>
      <script>
        const hour = new Date().getHours();
        document.getElementById('greeting').textContent =
          hour < 12 ? 'Good morning.' : hour < 17 ? 'Good afternoon.' : 'Good evening.';
        document.getElementById('search').addEventListener('submit', event => {
          event.preventDefault();
          const query = document.getElementById('query').value.trim();
          if (query) window.webkit.messageHandlers.novaNavigate.postMessage(query);
        });
      </script>
    </body>
    </html>
    """#

    static func javascriptLiteral(_ value: Any, fallback: String) -> String {
        let encoded = (try? JSONSerialization.data(withJSONObject: value, options: [.fragmentsAllowed]))
            .flatMap { String(data: $0, encoding: .utf8) } ?? fallback
        return encoded.replacingOccurrences(of: "<", with: "\\u003c")
            .replacingOccurrences(of: ">", with: "\\u003e")
            .replacingOccurrences(of: "&", with: "\\u0026")
    }

    static func searchHTML(query: String, cached: [String: Any] = [:]) -> String {
        guard let queryMarker = searchPage.range(of: "__NOVA_QUERY__"),
              let cacheMarker = searchPage.range(of: "__NOVA_CACHED__"),
              queryMarker.upperBound <= cacheMarker.lowerBound else { return searchPage }
        return String(searchPage[..<queryMarker.lowerBound])
            + javascriptLiteral(query, fallback: "\"\"")
            + String(searchPage[queryMarker.upperBound..<cacheMarker.lowerBound])
            + javascriptLiteral(cached, fallback: "{}")
            + String(searchPage[cacheMarker.upperBound...])
    }

    static let searchPage = #"""
    <!doctype html>
    <html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Nova Search</title><style>
    :root{color-scheme:dark;font-family:-apple-system,BlinkMacSystemFont,"SF Pro Display",sans-serif}
    *{box-sizing:border-box}body{margin:0;min-height:100vh;color:#f2f4ff;background:radial-gradient(ellipse at 95% -10%,#5443a035,transparent 38%),#0d1222}
    header{position:sticky;top:0;z-index:2;background:#11172a;border-bottom:1px solid #c7d2ff1a}
    .top{max-width:1180px;margin:auto;display:flex;align-items:center;gap:26px;padding:24px 34px 12px}.brand{display:flex;align-items:center;gap:10px;white-space:nowrap;font-size:13px;font-weight:760;letter-spacing:.13em;color:#e4e6ff}.mark{display:grid;place-items:center;width:34px;height:34px;border-radius:12px;color:#fff;font-size:20px;background:linear-gradient(140deg,#719eff,#9c6bea);box-shadow:0 7px 22px #776eff55}
    form{display:flex;align-items:center;gap:12px;flex:1;max-width:720px;padding:7px 8px 7px 18px;border:1px solid #aabaff30;border-radius:22px;background:#ffffff0d;box-shadow:0 8px 30px #0003}form:focus-within{border-color:#a499ff;box-shadow:0 0 0 3px #8b80ff22}
    .search-icon{color:#a8b3e5;font-size:19px}input{flex:1;min-width:0;color:#fff;background:transparent;border:0;outline:0;font:inherit;font-size:15px}button{font:inherit;cursor:pointer}.submit{border:0;border-radius:15px;padding:10px 17px;background:linear-gradient(120deg,#718dff,#956ce9);color:white;font-weight:650}
    nav{max-width:1180px;margin:auto;padding:0 34px 0 175px;display:flex;gap:8px;overflow:auto}nav button{position:relative;border:0;background:transparent;color:#9ba8c9;padding:15px 17px;font-size:13px;white-space:nowrap}nav button:hover{color:#fff}nav button[aria-selected="true"]{color:#c6baff;font-weight:650}nav button[aria-selected="true"]:after{content:"";position:absolute;height:3px;bottom:0;left:12px;right:12px;background:linear-gradient(90deg,#7ca8ff,#c294ff);border-radius:3px}
    nav .google-overview{align-self:center;margin:5px 0 5px auto;padding:9px 13px;border:1px solid #aabaff30;border-radius:999px;color:#d8d2ff;text-decoration:none;font-size:12px;font-weight:600;white-space:nowrap}nav .google-overview:hover{background:#ffffff0d;color:#fff}
    main{max-width:1180px;margin:auto;padding:27px 34px 90px 175px}.summary{color:#8996b6;font-size:12px;margin:0 0 26px}#results{max-width:760px}.result{display:block;padding:0 0 26px;margin-bottom:22px;color:inherit;text-decoration:none;border-bottom:1px solid #b1bfff12}.result:hover .title{text-decoration:underline}
    .site{display:flex;align-items:center;gap:10px;color:#b7c1dc;font-size:12px;overflow-wrap:anywhere}.site-icon{display:grid;place-items:center;width:29px;height:29px;flex:none;border-radius:10px;color:#e1dcff;background:linear-gradient(140deg,#465987,#5e477d);font-weight:700}.title{font-size:20px;line-height:1.3;font-weight:600;margin:9px 0 6px;color:#adbdff}.snippet{color:#aab5ce;font-size:14px;line-height:1.55;margin:0}.status{color:#aab3ce;line-height:1.6;padding:16px 0}.provider{margin-top:30px;color:#7f89a7;font-size:11px}
    #results.grid{max-width:950px;display:grid;grid-template-columns:repeat(auto-fill,minmax(190px,1fr));gap:18px}#results.grid .result{padding:0;margin:0;border:0}#results.grid img{width:100%;aspect-ratio:4/3;object-fit:cover;border-radius:16px;background:#ffffff0a}#results.grid .title{font-size:14px;line-height:1.4;margin:7px 0}#results.grid .site{font-size:11px}#results.grid .site-icon{width:22px;height:22px;border-radius:7px}
    #results.videos .result{display:flex;gap:18px;align-items:flex-start}#results.videos img{width:180px;aspect-ratio:16/9;object-fit:cover;border-radius:14px;background:#ffffff0a}#results.videos .details{flex:1;min-width:0}
    @media(max-width:650px){.top{padding:18px 16px 10px;gap:12px;flex-wrap:wrap}.brand{width:100%}form{width:100%}nav{padding:0 12px}nav button{padding:14px 12px}main{padding:24px 18px 60px}#results.videos img{width:110px}}
    /* Frost search styling: keep the working search UI, follow the macOS theme. */
    :root{color-scheme:light dark}
    body{background:#17181c}
    header{background:rgba(30,31,37,.94);border-bottom:1px solid #ffffff17}
    form{border-radius:14px;background:rgba(255,255,255,.065);border-color:#ffffff1b;box-shadow:none}
    form:focus-within{border-color:#a3aaf2;box-shadow:0 0 0 3px #9da9e32b}
    .submit{background:#788be5;border-radius:10px}
    .result{border-bottom-color:#ffffff12}
    .title{color:#b7c4ff}
    @media(prefers-color-scheme:light){
      body{background:#fbfbfd;color:#1d1d1f}
      header{background:rgba(248,248,250,.96);border-bottom-color:#dedee5}
      .brand{color:#292930}
      .mark{background:linear-gradient(145deg,#8ea3f2,#7886e0);box-shadow:none}
      form{background:rgba(255,255,255,.9);border-color:#dedee5;box-shadow:0 3px 15px #17172707}
      input{color:#1d1d1f}
      .search-icon,.summary,.provider{color:#767683}
      nav button{color:#747482}
      nav button:hover,nav button[aria-selected="true"]{color:#5568c4}
      nav button[aria-selected="true"]:after{background:#7184dc}
      .site{color:#777784}
      .title{color:#425ec7}
      .snippet{color:#5e5e69}
      .result{border-bottom-color:#e7e7ec}
      .status{color:#666674}
    }
    </style></head><body><header><div class="top"><div class="brand"><span class="mark">✦</span>NOVA</div><form id="search"><span class="search-icon">⌕</span><input id="query" aria-label="Search Nova or enter a website" placeholder="Search Nova or enter a website"><button class="submit">Search</button></form></div>
    <nav aria-label="Search categories"><button type="button" data-type="all" aria-selected="true">✦ &nbsp;All</button><button type="button" data-type="images" aria-selected="false">▧ &nbsp;Images</button><button type="button" data-type="videos" aria-selected="false">▷ &nbsp;Videos</button><button type="button" data-type="news" aria-selected="false">▤ &nbsp;News</button><a class="google-overview" id="googleOverview" href="#" title="Open Google Search; an AI Overview may appear when available">✧ &nbsp;Google AI Overview ↗</a></nav></header>
    <main><p class="summary" id="summary">Searching with Nova…</p><section id="results" aria-live="polite"></section><p class="provider" id="provider"></p></main>
    <script>
    const query=__NOVA_QUERY__, field=document.getElementById('query'), results=document.getElementById('results');field.value=query;
    const googleOverview=document.getElementById('googleOverview');googleOverview.href='https://www.google.com/search?q='+encodeURIComponent(query);
    googleOverview.addEventListener('click',event=>{event.preventDefault();const currentQuery=field.value.trim()||query;if(currentQuery)window.webkit.messageHandlers.novaNavigate.postMessage('https://www.google.com/search?q='+encodeURIComponent(currentQuery))});
    document.getElementById('search').addEventListener('submit',event=>{event.preventDefault();const value=field.value.trim();if(value) window.webkit.messageHandlers.novaNavigate.postMessage(value)});
    const summary=document.getElementById('summary'),provider=document.getElementById('provider');let sequence=0,activeRequest=null;const searchCache=new Map(Object.entries(__NOVA_CACHED__));
    function status(message){results.replaceChildren();const p=document.createElement('p');p.className='status';p.textContent=message;results.append(p)}
    function webURL(value){try{const url=new URL(value);return ['https:','http:'].includes(url.protocol)?url:null}catch{return null}}
    function video(item){const raw=String(item.snippet||'').match(/\]\((https?:\/\/[^)\s]+)\)/);const candidate=webURL(raw?raw[1]:item.url);if(!candidate)return null;
      const host=candidate.hostname.toLowerCase(), direct=/(^|\.)(youtube\.com|youtu\.be|vimeo\.com|dailymotion\.com|tiktok\.com)$/.test(host), player=/(^|\.)bing\.com$/.test(host)&&candidate.pathname.startsWith('/videos/');
      if(!direct&&!player)return null;if(player)candidate.protocol='https:';
      const thumb=webURL(item.imageUrl||item.url);if(thumb&&/(^|\.)mm\.bing\.net$/.test(thumb.hostname))thumb.protocol='https:';
      return {url:candidate,thumb:thumb&&thumb.href!==candidate.href?thumb:null,title:String(item.title||'Video').replace(/^!\[Image\s*\d*:\s*/i,'')};}
    function addResult(item,type){const clip=type==='videos'?video(item):null,url=type==='videos'?clip?.url:webURL(item.url);if(!url)return false;
      const image=type==='images'?webURL(item.imageUrl):(clip?.thumb||null);if(type==='images'&&!image)return false;
      const link=document.createElement('a');link.className='result';link.href=url.href;
      if(image){const img=document.createElement('img');img.src=image.href;img.alt='';img.loading='lazy';img.referrerPolicy='no-referrer';link.append(img)}
      const details=document.createElement('div');details.className='details';const site=document.createElement('div');site.className='site';
      const icon=document.createElement('span');icon.className='site-icon';icon.textContent=url.hostname.replace(/^www\./,'').charAt(0).toUpperCase();
      const host=document.createElement('span');host.textContent=url.hostname;site.append(icon,host);
      const title=document.createElement('div');title.className='title';title.textContent=clip?.title||item.title||url.hostname;
      const snippet=document.createElement('p');snippet.className='snippet';snippet.textContent=type==='videos'?'':String(item.snippet||'').replace(/\[[^\]]+\]\([^)]+\)/g,'');
      details.append(site,title,snippet);link.append(details);results.append(link);return true;}
    async function search(type){const current=++sequence;if(activeRequest)activeRequest.abort();document.querySelectorAll('nav button').forEach(button=>button.setAttribute('aria-selected',String(button.dataset.type===type)));
      results.className=type==='images'?'grid':type==='videos'?'videos':'';provider.textContent='';summary.textContent='Searching '+(type==='all'?'the web':type)+' for “'+query+'”…';status('Looking for results…');
      try{let data;const cached=searchCache.get(type);if(cached&&Date.now()-cached.time<300000){data=cached.data;activeRequest=null}else{activeRequest=new AbortController();
        const searchPath='/api/search?q='+encodeURIComponent(query)+'&type='+encodeURIComponent(type);
        let searchError=null;
        for(const origin of ['https://nova-os-browser.vercel.app','https://nova-browser-frost.vercel.app']){
          try{
            const response=await fetch(origin+searchPath,{cache:'no-store',signal:activeRequest.signal});
            if(!response.ok)throw new Error('Search service returned '+response.status);
            const payload=await response.json();
            if(!payload||!Array.isArray(payload.results))throw new Error('Invalid search response');
            data=payload;break;
          }catch(error){if(activeRequest.signal.aborted)throw error;searchError=error}
        }
        if(!data)throw searchError||new Error('Search unavailable');
        if(current!==sequence)return;searchCache.set(type,{time:Date.now(),data});window.webkit?.messageHandlers?.novaCache?.postMessage({query,type,data});activeRequest=null}if(current!==sequence)return;
        results.replaceChildren();const items=Array.isArray(data.results)?data.results:[];let count=0;for(const item of items)if(addResult(item,type))count++;
        summary.textContent=(count?count+' results':'No results')+' for “'+query+'”';if(!count)status('No '+(type==='all'?'web':type)+' results found. Try another search.');
        if(type==='videos'){const more=document.createElement('a');more.className='result';more.href='https://www.youtube.com/results?search_query='+encodeURIComponent(query);const label=document.createElement('span');label.className='title';label.textContent='Browse videos on YouTube ↗';more.append(label);results.append(more)}
        if(data.provider)provider.textContent='Results provided by '+data.provider;
      }catch(error){if(current===sequence&&error.name!=='AbortError'){activeRequest=null;summary.textContent='Search unavailable';status('Nova Search could not connect. Check your internet connection and try again.')}}}
    document.querySelectorAll('nav button').forEach(button=>button.addEventListener('click',()=>search(button.dataset.type)));search('all');
    </script></body></html>
    """#
}

@MainActor
@main
private struct NovaOSMacApp {
    static func main() {
        let application = NSApplication.shared
        let delegate = AppDelegate()
        application.delegate = delegate
        application.setActivationPolicy(.regular)
        withExtendedLifetime(delegate) {
            application.run()
        }
    }
}

@MainActor
private final class FrostTabStackView: NSStackView {
    var onTabDrop: ((UUID, UUID) -> Bool)?

    override func draggingEntered(_ sender: NSDraggingInfo) -> NSDragOperation {
        sender.draggingPasteboard.string(forType: FlowDraggableTabButton.tabPasteboardType) == nil ? [] : .move
    }

    override func performDragOperation(_ sender: NSDraggingInfo) -> Bool {
        guard let rawSource = sender.draggingPasteboard.string(forType: FlowDraggableTabButton.tabPasteboardType),
              let source = UUID(uuidString: rawSource),
              let target = identifier.flatMap({ UUID(uuidString: $0.rawValue) }) else { return false }
        return onTabDrop?(source, target) ?? false
    }
    var isActiveTab = false {
        didSet { needsDisplay = true }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let shape = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 9, yRadius: 9)
        if isActiveTab {
            NSColor.controlAccentColor.withAlphaComponent(0.14).setFill()
            shape.fill()
            NSColor.controlAccentColor.withAlphaComponent(0.20).setStroke()
            shape.lineWidth = 1
            shape.stroke()
        } else {
            NSColor.labelColor.withAlphaComponent(0.035).setFill()
            shape.fill()
        }
    }
}

@MainActor
private final class BrowserTab {
    let id: UUID
    let webView: WKWebView
    let button: NSButton
    let closeButton: NSButton
    let itemView: FrostTabStackView
    var progressObservation: NSKeyValueObservation?
    var titleObservation: NSKeyValueObservation?
    var isInternalPage = false
    var hasLoaded = false
    var sessionEntry: SessionEntry
    var isPinned = false
    var faviconURLString: String?
    var faviconRequestID: UUID?

    init(id: UUID, webView: WKWebView, button: NSButton, closeButton: NSButton, itemView: FrostTabStackView, sessionEntry: SessionEntry) {
        self.id = id
        self.webView = webView
        self.button = button
        self.closeButton = closeButton
        self.itemView = itemView
        self.sessionEntry = sessionEntry
    }
}

private struct SessionEntry: Codable {
    enum Kind: String, Codable { case home, search, website }
    var kind: Kind
    var value: String?
    var cached: [SavedSearchResult] = []
}

private struct SavedSearchResult: Codable {
    var type: String
    var data: Data
    var savedAt: Date
}

private struct HistoryEntry: Codable {
    var id: UUID
    var title: String
    var sessionEntry: SessionEntry
    var visitedAt: Date
}

private struct AddressSuggestion {
    var title: String
    var detail: String
    var icon: String
    var sessionEntry: SessionEntry
}

@MainActor
private final class BrowserDownload {
    enum State { case waiting, downloading, complete, failed }
    let id = UUID()
    let download: WKDownload
    var filename: String
    var destination: URL?
    var state: State = .waiting
    var errorMessage: String?
    var progressObservation: NSKeyValueObservation?

    init(download: WKDownload, filename: String) {
        self.download = download
        self.filename = filename
    }
}

@MainActor
private final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate, NSTextFieldDelegate, NSSearchFieldDelegate, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler, WKDownloadDelegate {
    private struct SavedSession: Codable {
        var tabs: [SessionEntry]
        var selectedIndex: Int
    }
    private struct Bookmark: Codable {
        var id: UUID
        var title: String
        var url: String
    }
    private struct SearchKey: Hashable { let query: String; let type: String }
    private struct CachedSearch { let data: [String: Any]; let time: Date }
    private static let sessionDefaultsKey = "NovaOS.savedSession.v1"
    private static let bookmarksDefaultsKey = "NovaOS.bookmarks.v1"
    private static let historyDefaultsKey = "NovaOS.history.v1"
    private var window: NSWindow!
    private var tabBar: NSStackView!
    private var contentHost: NSView!
    private var addressField: NSSearchField!
    private var progressIndicator: NSProgressIndicator!
    private var backButton: NSButton!
    private var forwardButton: NSButton!
    private var reloadButton: NSButton!
    private var bookmarkButton: NSButton!
    private var bookmarksMenu: NSMenu!
    private var historyMenu: NSMenu!
    private var downloadsMenu: NSMenu!
    private var downloadsButton: NSButton!
    private var addressPopover: NSPopover!
    private var addressSuggestionStack: NSStackView!
    private var addressSuggestionEntries: [String: SessionEntry] = [:]
    private var tabs: [BrowserTab] = []
    private var selectedTabID: UUID?
    private var updaterController: SPUStandardUpdaterController!
    private var recentSearches: [SearchKey: CachedSearch] = [:]
    private var bookmarks: [Bookmark] = []
    private var history: [HistoryEntry] = []
    private var downloads: [BrowserDownload] = []
    private var pendingSessionSave: DispatchWorkItem?
    private var orbitPalette: OrbitCommandPaletteController?
    private var orbitFinder: OrbitFindController?
    private var recentlyClosedTabs: [SessionEntry] = []
    private var recentlyClosedBySpace: [UUID: [SessionEntry]] = [:]
    private var hasShownSpaceSaveFailure = false
    private var flowState = FlowState.fresh()
    private var spacesMenu: NSMenu!
    private var flowGallery = FlowGalleryController()
    private var flowReader = FlowReaderController()
    private let dimension = DimensionController()
    func applicationDidFinishLaunching(_ notification: Notification) {
        updaterController = SPUStandardUpdaterController(
            startingUpdater: true,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )
        loadBookmarks()
        loadHistory()
        configureMenu()
        createWindow()
        restoreSession()
    }

    func applicationWillTerminate(_ notification: Notification) {
        dimension.close()
        saveSession()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    private func createWindow() {
        window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 1360, height: 860),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = NovaOS.appName
        window.appearance = nil // Follow the user’s system Light/Dark setting.
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.backgroundColor = .windowBackgroundColor
        window.minSize = NSSize(width: 820, height: 600)
        window.center()

        tabBar = NSStackView()
        tabBar.orientation = .horizontal
        tabBar.alignment = .centerY
        tabBar.distribution = .fill
        tabBar.spacing = 5
        tabBar.edgeInsets = NSEdgeInsets(top: 0, left: 6, bottom: 0, right: 6)

        let tabScrollView = NSScrollView()
        tabScrollView.translatesAutoresizingMaskIntoConstraints = false
        tabScrollView.drawsBackground = false
        tabScrollView.hasHorizontalScroller = true
        tabScrollView.hasVerticalScroller = false
        tabScrollView.borderType = .noBorder

        let newTabButton = makeSymbolButton("plus", tooltip: "New Tab", action: #selector(newTab))
        let tabStrip = NSVisualEffectView()
        tabStrip.material = .titlebar
        tabStrip.blendingMode = .withinWindow
        tabStrip.state = .followsWindowActiveState
        tabStrip.translatesAutoresizingMaskIntoConstraints = false
        tabStrip.addSubview(tabScrollView)
        tabBar.addArrangedSubview(newTabButton)
        NSLayoutConstraint.activate([
            tabScrollView.leadingAnchor.constraint(equalTo: tabStrip.leadingAnchor, constant: 8),
            tabScrollView.trailingAnchor.constraint(equalTo: tabStrip.trailingAnchor, constant: -8),
            tabScrollView.centerYAnchor.constraint(equalTo: tabStrip.centerYAnchor),
            tabScrollView.heightAnchor.constraint(equalToConstant: 34),
            tabStrip.heightAnchor.constraint(equalToConstant: 40)
        ])

        tabBar.translatesAutoresizingMaskIntoConstraints = false
        tabScrollView.documentView = tabBar
        tabBar.heightAnchor.constraint(equalTo: tabScrollView.contentView.heightAnchor).isActive = true

        let navigationBar = makeNavigationBar()
        navigationBar.translatesAutoresizingMaskIntoConstraints = false
        let chrome = NSVisualEffectView()
        chrome.material = .headerView
        chrome.blendingMode = .withinWindow
        chrome.state = .followsWindowActiveState
        chrome.translatesAutoresizingMaskIntoConstraints = false
        chrome.addSubview(tabStrip)
        chrome.addSubview(navigationBar)
        NSLayoutConstraint.activate([
            tabStrip.leadingAnchor.constraint(equalTo: chrome.leadingAnchor),
            tabStrip.trailingAnchor.constraint(equalTo: chrome.trailingAnchor),
            tabStrip.topAnchor.constraint(equalTo: chrome.topAnchor),
            navigationBar.leadingAnchor.constraint(equalTo: chrome.leadingAnchor),
            navigationBar.trailingAnchor.constraint(equalTo: chrome.trailingAnchor),
            navigationBar.topAnchor.constraint(equalTo: tabStrip.bottomAnchor),
            navigationBar.bottomAnchor.constraint(equalTo: chrome.bottomAnchor),
            navigationBar.heightAnchor.constraint(equalToConstant: 54),
            chrome.heightAnchor.constraint(equalToConstant: 94)
        ])

        progressIndicator = NSProgressIndicator()
        progressIndicator.translatesAutoresizingMaskIntoConstraints = false
        progressIndicator.style = .bar
        progressIndicator.isIndeterminate = false
        progressIndicator.minValue = 0
        progressIndicator.maxValue = 1
        progressIndicator.doubleValue = 0
        progressIndicator.isHidden = true

        contentHost = NSView()
        contentHost.translatesAutoresizingMaskIntoConstraints = false

        let container = NSView(frame: NSRect(origin: .zero, size: window.contentLayoutRect.size))
        container.autoresizingMask = [.width, .height]
        container.addSubview(contentHost)
        container.addSubview(chrome)
        container.addSubview(progressIndicator)
        window.contentView = container
        NSLayoutConstraint.activate([
            chrome.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            chrome.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            chrome.topAnchor.constraint(equalTo: container.topAnchor),
            contentHost.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            contentHost.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            contentHost.topAnchor.constraint(equalTo: chrome.bottomAnchor),
            c…11403 tokens truncated…aces",
                          detail: "NOVA OS could not save your workspace state. Check available disk space and permissions before quitting.")
        }
    }

    private func configureMenu() {
        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu()
        let aboutItem = NSMenuItem(title: "About Nova OS", action: #selector(showAbout), keyEquivalent: "")
        aboutItem.target = self
        appMenu.addItem(aboutItem)
        let updateItem = NSMenuItem(
            title: "Check for Updates…",
            action: #selector(SPUStandardUpdaterController.checkForUpdates(_:)),
            keyEquivalent: ""
        )
        updateItem.target = updaterController
        appMenu.addItem(updateItem)
        let appNewTabItem = NSMenuItem(title: "New Tab", action: #selector(newTab), keyEquivalent: "t")
        appNewTabItem.target = self
        appMenu.addItem(appNewTabItem)
        let homeItem = NSMenuItem(title: "Open Nova OS Home", action: #selector(openHome), keyEquivalent: "")
        homeItem.target = self
        appMenu.addItem(homeItem)
        appMenu.addItem(.separator())
        let quitItem = NSMenuItem(title: "Quit Nova OS", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        quitItem.target = NSApp
        appMenu.addItem(quitItem)
        appMenuItem.submenu = appMenu
        mainMenu.addItem(appMenuItem)

        let spacesItem = NSMenuItem(title: "Spaces", action: nil, keyEquivalent: "")
        spacesMenu = NSMenu(title: "Spaces")
        spacesMenu.delegate = self
        spacesItem.submenu = spacesMenu
        mainMenu.addItem(spacesItem)

        let fileMenuItem = NSMenuItem(title: "File", action: nil, keyEquivalent: "")
        let fileMenu = NSMenu(title: "File")
        let commandsItem = NSMenuItem(title: "NOVA Command Palette", action: #selector(showOrbitPalette), keyEquivalent: "k")
        commandsItem.target = self
        fileMenu.addItem(commandsItem)
        let morphItem = NSMenuItem(title: "NOVA Morph", action: #selector(showMorph), keyEquivalent: "m")
        morphItem.keyEquivalentModifierMask = [.command, .shift]
        morphItem.target = self
        fileMenu.addItem(morphItem)
        let dimensionItem = NSMenuItem(title: "NOVA Dimension", action: #selector(showDimension), keyEquivalent: "d")
        dimensionItem.keyEquivalentModifierMask = [.command, .shift]
        dimensionItem.target = self
        fileMenu.addItem(dimensionItem)
        let galleryItem = NSMenuItem(title: "Visual Tab Gallery", action: #selector(showFlowGallery), keyEquivalent: "g")
        galleryItem.keyEquivalentModifierMask = [.command, .shift]
        galleryItem.target = self
        fileMenu.addItem(galleryItem)
        let readerItem = NSMenuItem(title: "Focus Reader", action: #selector(showFocusReader), keyEquivalent: "r")
        readerItem.keyEquivalentModifierMask = [.command, .shift]
        readerItem.target = self
        fileMenu.addItem(readerItem)
        let pinItem = NSMenuItem(title: "Pin / Unpin Current Tab", action: #selector(toggleCurrentTabPin), keyEquivalent: "")
        pinItem.target = self
        fileMenu.addItem(pinItem)
        let findItem = NSMenuItem(title: "Find in Page", action: #selector(showFindOnPage), keyEquivalent: "f")
        findItem.target = self
        fileMenu.addItem(findItem)
        fileMenu.addItem(.separator())
        let newTabItem = NSMenuItem(title: "New Tab", action: #selector(newTab), keyEquivalent: "t")
        newTabItem.target = self
        fileMenu.addItem(newTabItem)
        fileMenu.addItem(NSMenuItem(title: "Close Tab", action: #selector(closeSelectedTab), keyEquivalent: "w"))
        let reopenItem = NSMenuItem(title: "Reopen Closed Tab", action: #selector(reopenClosedTab), keyEquivalent: "t")
        reopenItem.keyEquivalentModifierMask = [.command, .shift]
        reopenItem.target = self
        fileMenu.addItem(reopenItem)
        for index in 1...9 {
            let item = NSMenuItem(title: "Switch to Tab \(index)", action: #selector(selectTabByNumber(_:)), keyEquivalent: String(index))
            item.tag = index - 1
            item.target = self
            fileMenu.addItem(item)
        }
        let reloadItem = NSMenuItem(title: "Reload", action: #selector(reloadPage), keyEquivalent: "r")
        reloadItem.target = self
        fileMenu.addItem(reloadItem)
        let focusItem = NSMenuItem(title: "Search or Enter Address", action: #selector(focusAddress), keyEquivalent: "l")
        focusItem.target = self
        fileMenu.addItem(focusItem)
        fileMenu.addItem(.separator())
        let downloadsFolderItem = NSMenuItem(title: "Show Downloads Folder", action: #selector(showDownloadsFolder), keyEquivalent: "")
        downloadsFolderItem.target = self
        fileMenu.addItem(downloadsFolderItem)
        fileMenuItem.submenu = fileMenu
        mainMenu.addItem(fileMenuItem)

        let bookmarksItem = NSMenuItem(title: "Bookmarks", action: nil, keyEquivalent: "")
        bookmarksMenu = NSMenu(title: "Bookmarks")
        bookmarksMenu.delegate = self
        bookmarksItem.submenu = bookmarksMenu
        mainMenu.addItem(bookmarksItem)

        let historyItem = NSMenuItem(title: "History", action: nil, keyEquivalent: "")
        historyMenu = NSMenu(title: "History")
        historyMenu.delegate = self
        historyItem.submenu = historyMenu
        mainMenu.addItem(historyItem)

        let downloadsItem = NSMenuItem(title: "Downloads", action: nil, keyEquivalent: "")
        downloadsMenu = NSMenu(title: "Downloads")
        downloadsMenu.delegate = self
        downloadsItem.submenu = downloadsMenu
        mainMenu.addItem(downloadsItem)

        let editMenuItem = NSMenuItem(title: "Edit", action: nil, keyEquivalent: "")
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(NSMenuItem(title: "Undo", action: NSSelectorFromString("undo:"), keyEquivalent: "z"))
        editMenu.addItem(NSMenuItem(title: "Redo", action: NSSelectorFromString("redo:"), keyEquivalent: "Z"))
        editMenu.addItem(.separator())
        editMenu.addItem(NSMenuItem(title: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x"))
        editMenu.addItem(NSMenuItem(title: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c"))
        editMenu.addItem(NSMenuItem(title: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v"))
        editMenu.addItem(NSMenuItem(title: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a"))
        editMenuItem.submenu = editMenu
        mainMenu.addItem(editMenuItem)

        NSApp.mainMenu = mainMenu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        if menu === spacesMenu {
            menu.removeAllItems()
            for (index, space) in flowState.spaces.enumerated() {
                let item = NSMenuItem(title: space.name, action: #selector(selectSpaceFromMenu(_:)), keyEquivalent: index < 8 ? String(index + 1) : "")
                item.keyEquivalentModifierMask = [.command, .option]
                item.target = self
                item.representedObject = space.id.uuidString
                item.state = space.id == flowState.activeSpaceID ? .on : .off
                menu.addItem(item)
            }
            menu.addItem(.separator())
            for (title, action) in [
                ("New Space…", #selector(addSpace)),
                ("Rename Current Space…", #selector(renameSpace)),
                ("Delete Current Space…", #selector(removeSpace))
            ] {
                let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
                item.target = self
                item.isEnabled = title != "Delete Current Space…" || flowState.spaces.count > 1
                menu.addItem(item)
            }
        } else if menu === bookmarksMenu {
            menu.removeAllItems()
            let addItem = NSMenuItem(title: isCurrentPageBookmarked ? "Remove Bookmark" : "Bookmark This Page", action: #selector(toggleCurrentBookmark), keyEquivalent: "d")
            addItem.target = self
            addItem.isEnabled = currentBookmarkURL != nil
            menu.addItem(addItem)
            if !bookmarks.isEmpty {
                menu.addItem(.separator())
                for bookmark in bookmarks.reversed() {
                    let item = NSMenuItem(title: bookmark.title, action: #selector(openBookmark(_:)), keyEquivalent: "")
                    item.target = self
                    item.representedObject = bookmark.url
                    item.toolTip = bookmark.url
                    menu.addItem(item)
                }
                menu.addItem(.separator())
                let manageItem = NSMenuItem(title: "Manage Bookmarks…", action: #selector(manageBookmarks), keyEquivalent: "")
                manageItem.target = self
                menu.addItem(manageItem)
            }
        } else if menu === historyMenu {
            menu.removeAllItems()
            let clearItem = NSMenuItem(title: "Clear History", action: #selector(clearHistory), keyEquivalent: "")
            clearItem.target = self
            clearItem.isEnabled = !history.isEmpty
            menu.addItem(clearItem)
            menu.addItem(.separator())
            if history.isEmpty {
                let empty = NSMenuItem(title: "No Recent Pages", action: nil, keyEquivalent: "")
                empty.isEnabled = false
                menu.addItem(empty)
            } else {
                for entry in history.prefix(20) {
                    let item = NSMenuItem(title: entry.title, action: #selector(openHistoryEntry(_:)), keyEquivalent: "")
                    item.target = self
                    item.representedObject = entry
                    item.toolTip = entry.sessionEntry.value
                    menu.addItem(item)
                }
            }
        } else if menu === downloadsMenu {
            populateDownloadsMenu(menu)
        }
    }

    private func populateDownloadsMenu(_ menu: NSMenu) {
        menu.removeAllItems()
        let folderItem = NSMenuItem(title: "Show Downloads Folder", action: #selector(showDownloadsFolder), keyEquivalent: "")
        folderItem.target = self
        menu.addItem(folderItem)
        if !downloads.isEmpty { menu.addItem(.separator()) }
        if downloads.isEmpty {
            let empty = NSMenuItem(title: "No Downloads Yet", action: nil, keyEquivalent: "")
            empty.isEnabled = false
            menu.addItem(empty)
        } else {
            for item in downloads.prefix(20) {
                let status: String
                switch item.state {
                case .waiting: status = "Starting…"
                case .downloading: status = "\(Int(item.download.progress.fractionCompleted * 100))%"
                case .complete: status = "Downloaded"
                case .failed: status = item.errorMessage ?? "Failed"
                }
                let title = "\(item.filename)  ·  \(status)"
                let action: Selector = item.state == .complete ? #selector(openDownload(_:)) : #selector(cancelDownload(_:))
                let row = NSMenuItem(title: title, action: action, keyEquivalent: "")
                row.target = self
                row.representedObject = item.id.uuidString
                row.isEnabled = item.state == .complete || item.state == .downloading || item.state == .waiting
                menu.addItem(row)
            }
        }
        menu.addItem(.separator())
        let clearItem = NSMenuItem(title: "Clear Completed Downloads", action: #selector(clearCompletedDownloads), keyEquivalent: "")
        clearItem.target = self
        clearItem.isEnabled = downloads.contains { $0.state == .complete || $0.state == .failed }
        menu.addItem(clearItem)
    }

    private func trackDownload(_ download: WKDownload) {
        guard !downloads.contains(where: { $0.download === download }) else { return }
        let initialName = download.originalRequest?.url?.lastPathComponent ?? "Download"
        let item = BrowserDownload(download: download, filename: initialName.isEmpty ? "Download" : initialName)
        item.state = .downloading
        item.progressObservation = download.progress.observe(\.fractionCompleted, options: [.new]) { [weak item] progress, _ in
            DispatchQueue.main.async {
                guard let item else { return }
                if item.state == .downloading && progress.fractionCompleted >= 1 { item.state = .complete }
            }
        }
        downloads.insert(item, at: 0)
        download.delegate = self
    }

    private func downloadItem(id: String?) -> BrowserDownload? {
        guard let id else { return nil }
        return downloads.first { $0.id.uuidString == id }
    }

    private func destinationURL(for suggestedFilename: String) -> URL? {
        guard let directory = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first else { return nil }
        let safeName = URL(fileURLWithPath: suggestedFilename).lastPathComponent
        let filename = safeName.isEmpty ? "Download" : safeName
        let base = (filename as NSString).deletingPathExtension
        let ext = (filename as NSString).pathExtension
        var candidate = directory.appendingPathComponent(filename)
        var suffix = 2
        while FileManager.default.fileExists(atPath: candidate.path) {
            let name = ext.isEmpty ? "\(base) \(suffix)" : "\(base) \(suffix).\(ext)"
            candidate = directory.appendingPathComponent(name)
            suffix += 1
        }
        return candidate
    }

    @objc private func showDownloadsMenu(_ sender: NSButton) {
        populateDownloadsMenu(downloadsMenu)
        downloadsMenu.popUp(positioning: nil, at: NSPoint(x: 0, y: sender.bounds.height), in: sender)
    }

    @objc private func showDownloadsFolder() {
        guard let directory = FileManager.default.urls(for: .downloadsDirectory, in: .userDomainMask).first else { return }
        NSWorkspace.shared.open(directory)
    }

    @objc private func openDownload(_ sender: NSMenuItem) {
        guard let item = downloadItem(id: sender.representedObject as? String),
              item.state == .complete, let url = item.destination else { return }
        NSWorkspace.shared.activateFileViewerSelecting([url])
    }

    @objc private func cancelDownload(_ sender: NSMenuItem) {
        guard let item = downloadItem(id: sender.representedObject as? String),
              item.state == .waiting || item.state == .downloading else { return }
        item.download.cancel { [weak item] _ in
            DispatchQueue.main.async {
                item?.state = .failed
                item?.errorMessage = "Cancelled"
            }
        }
    }

    @objc private func clearCompletedDownloads() {
        downloads.removeAll { $0.state == .complete || $0.state == .failed }
    }

    private var currentBookmarkURL: URL? {
        guard let tab = selectedTab, !tab.isInternalPage, let url = tab.webView.url,
              ["https", "http"].contains(url.scheme?.lowercased() ?? "") else { return nil }
        return url
    }

    private var isCurrentPageBookmarked: Bool {
        guard let url = currentBookmarkURL else { return false }
        return bookmarks.contains { $0.url == url.absoluteString }
    }

    private func updateBookmarkButton() {
        let url = currentBookmarkURL
        bookmarkButton?.isEnabled = url != nil
        bookmarkButton?.image = NSImage(
            systemSymbolName: isCurrentPageBookmarked ? "star.fill" : "star",
            accessibilityDescription: isCurrentPageBookmarked ? "Remove bookmark" : "Bookmark this page"
        )
        bookmarkButton?.toolTip = isCurrentPageBookmarked ? "Remove bookmark" : "Bookmark this page"
        bookmarkButton?.contentTintColor = isCurrentPageBookmarked
            ? NSColor(srgbRed: 0.93, green: 0.79, blue: 1, alpha: 1)
            : NSColor(srgbRed: 0.75, green: 0.78, blue: 0.96, alpha: 1)
    }

    @objc private func toggleCurrentBookmark() {
        guard let tab = selectedTab, let url = currentBookmarkURL else { return }
        if let existing = bookmarks.firstIndex(where: { $0.url == url.absoluteString }) {
            bookmarks.remove(at: existing)
        } else {
            let title = tab.webView.title?.trimmingCharacters(in: .whitespacesAndNewlines)
            bookmarks.append(Bookmark(
                id: UUID(),
                title: title.flatMap { $0.isEmpty ? nil : $0 } ?? url.host ?? url.absoluteString,
                url: url.absoluteString
            ))
        }
        saveBookmarks()
        updateBookmarkButton()
    }

    @objc private func openBookmark(_ sender: NSMenuItem) {
        guard let rawURL = sender.representedObject as? String, let tab = selectedTab else { return }
        navigate(rawURL, in: tab)
    }

    @objc private func manageBookmarks() {
        guard !bookmarks.isEmpty else { return }
        let chooser = NSPopUpButton(frame: NSRect(x: 0, y: 0, width: 320, height: 28), pullsDown: false)
        for bookmark in bookmarks {
            chooser.addItem(withTitle: bookmark.title)
            chooser.lastItem?.representedObject = bookmark.id.uuidString
        }
        let alert = NSAlert()
        alert.messageText = "Manage Nova Bookmarks"
        alert.informativeText = "Choose a bookmark to remove."
        alert.accessoryView = chooser
        alert.addButton(withTitle: "Remove")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn,
              let id = chooser.selectedItem?.representedObject as? String,
              let index = bookmarks.firstIndex(where: { $0.id.uuidString == id }) else { return }
        bookmarks.remove(at: index)
        saveBookmarks()
        updateBookmarkButton()
    }

    private func loadBookmarks() {
        guard let data = UserDefaults.standard.data(forKey: Self.bookmarksDefaultsKey),
              let saved = try? JSONDecoder().decode([Bookmark].self, from: data) else { return }
        bookmarks = saved.filter { bookmark in
            guard let url = URL(string: bookmark.url) else { return false }
            return ["https", "http"].contains(url.scheme?.lowercased() ?? "")
        }
    }

    private func saveBookmarks() {
        guard let data = try? JSONEncoder().encode(bookmarks) else { return }
        UserDefaults.standard.set(data, forKey: Self.bookmarksDefaultsKey)
    }

    private func recordHistory(for entry: SessionEntry, title: String) {
        guard entry.kind != .home, let value = entry.value, !value.isEmpty else { return }
        if entry.kind == .website {
            guard let url = URL(string: value), ["http", "https"].contains(url.scheme?.lowercased() ?? ""), url.host != nil else { return }
        }
        history.removeAll { $0.sessionEntry.kind == entry.kind && $0.sessionEntry.value == value }
        history.insert(HistoryEntry(
            id: UUID(),
            title: String(title.trimmingCharacters(in: .whitespacesAndNewlines).prefix(150)),
            sessionEntry: entry,
            visitedAt: Date()
        ), at: 0)
        if history.count > 100 { history = Array(history.prefix(100)) }
        saveHistory()
        addressField?.recentSearches = Array(history.filter { $0.sessionEntry.kind == .search }.prefix(12).compactMap { $0.sessionEntry.value })
    }

    private func loadHistory() {
        guard let data = UserDefaults.standard.data(forKey: Self.historyDefaultsKey),
              let saved = try? JSONDecoder().decode([HistoryEntry].self, from: data) else { return }
        history = saved.filter { entry in
            guard let value = entry.sessionEntry.value, !value.isEmpty,
                  entry.sessionEntry.kind != .home else { return false }
            if entry.sessionEntry.kind == .search { return value.utf8.count <= 2048 }
            guard let url = URL(string: value) else { return false }
            return ["http", "https"].contains(url.scheme?.lowercased() ?? "") && url.host != nil
        }.prefix(100).map { $0 }
    }

    private func saveHistory() {
        guard let data = try? JSONEncoder().encode(history) else { return }
        UserDefaults.standard.set(data, forKey: Self.historyDefaultsKey)
    }

    @objc private func openHistoryEntry(_ sender: NSMenuItem) {
        guard let entry = sender.representedObject as? HistoryEntry, let tab = selectedTab else { return }
        openSessionEntry(entry.sessionEntry, in: tab)
    }

    @objc private func clearHistory() {
        history.removeAll()
        saveHistory()
        addressField?.recentSearches = []
        if addressPopover?.isShown == true { addressPopover.performClose(nil) }
    }

    @objc private func newTab() {
        guard tabs.count < 40 else {
            showFlowAlert("Space tab limit", detail: "A Space can contain up to 40 tabs. Close a tab or open another Space.")
            return
        }
        _ = createTab()
    }

    @objc private func selectTabFromButton(_ sender: NSButton) {
        guard let tab = tab(id: sender.identifier?.rawValue) else { return }
        selectTab(tab)
    }

    @objc private func closeTabFromButton(_ sender: NSButton) {
        closeTab(id: sender.identifier?.rawValue)
    }

    @objc private func closeSelectedTab() {
        closeTab(id: selectedTabID?.uuidString)
    }

    private func closeTab(id: String?) {
        guard let tab = tab(id: id), let index = tabs.firstIndex(where: { $0.id == tab.id }) else { return }
        guard tabs.count > 1 else {
            // Closing the final pinned tab resets it to a regular New Tab.
            if tab.isPinned {
                tab.isPinned = false
            }
            if tab.sessionEntry.kind != .home {
                recentlyClosedTabs.insert(tab.sessionEntry, at: 0)
                recentlyClosedTabs = Array(recentlyClosedTabs.prefix(12))
            }
            tab.sessionEntry = SessionEntry(kind: .home, value: nil)
            tab.isInternalPage = true
            tab.hasLoaded = true
            tab.webView.loadHTMLString(NovaOS.newTabHTML, baseURL: nil)
            refreshTabStripOrder()
            scheduleSessionSave()
            return
        }

        let wasSelected = tab.id == selectedTabID
        if tab.sessionEntry.kind != .home {
            recentlyClosedTabs.insert(tab.sessionEntry, at: 0)
            recentlyClosedTabs = Array(recentlyClosedTabs.prefix(12))
        }
        tab.itemView.removeFromSuperview()
        tab.webView.stopLoading()
        tabs.remove(at: index)
        if wasSelected {
            let nextTab = tabs[min(index, tabs.count - 1)]
            selectTab(nextTab)
        }
        scheduleSessionSave()
    }

    @objc private func goBack() {
        selectedTab?.webView.goBack()
    }

    @objc private func goForward() {
        selectedTab?.webView.goForward()
    }

    @objc private func reloadPage() {
        guard let webView = selectedTab?.webView else { return }
        if webView.isLoading {
            webView.stopLoading()
        } else {
            webView.reload()
        }
    }

    @objc private func openHome() {
        guard let tab = selectedTab else { return }
        tab.webView.load(URLRequest(url: NovaOS.homeURL))
    }

    @objc private func navigateFromAddressField(_ sender: NSSearchField) {
        guard let tab = selectedTab else { return }
        if addressPopover?.isShown == true { addressPopover.performClose(nil) }
        navigate(sender.stringValue, in: tab)
    }

    @objc private func focusAddress() {
        window.makeFirstResponder(addressField)
        addressField.selectText(nil)
        refreshAddressSuggestions(for: "")
    }

    @objc private func showAbout() {
        NSApp.orderFrontStandardAboutPanel(options: [
            .applicationName: NovaOS.appName,
            .applicationVersion: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0",
            .version: "Mac app"
        ])
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        updateNavigationButtons()
        if let tab = tab(for: webView) {
            tab.faviconURLString = nil
            tab.faviconRequestID = UUID()
            tab.button.image = NSImage(systemSymbolName: tab.isInternalPage ? "sparkle" : "globe", accessibilityDescription: "Page icon")
        }
        if let tab = tab(for: webView), tab.id == selectedTabID {
            reloadButton?.image = NSImage(systemSymbolName: "xmark", accessibilityDescription: "Stop Loading")
            progressIndicator.alphaValue = 1
            progressIndicator.doubleValue = max(webView.estimatedProgress, 0.08)
            progressIndicator.isHidden = false
        }
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        guard let tab = tab(for: webView) else { return }
        if !tab.isInternalPage, let url = webView.url,
           ["https", "http"].contains(url.scheme?.lowercased() ?? "") {
            tab.sessionEntry = SessionEntry(kind: .website, value: url.absoluteString)
            let title = webView.title?.trimmingCharacters(in: .whitespacesAndNewlines)
            recordHistory(for: tab.sessionEntry, title: title.flatMap { $0.isEmpty ? nil : $0 } ?? url.host ?? url.absoluteString)
            scheduleSessionSave()
        }
        if !tab.isInternalPage, let url = webView.url {
            let rules = MorphController.remembered(for: url)
            if !rules.isEmpty { MorphController.apply(rules, to: webView, pageURL: url) }
        }
        updateTab(tab)
        loadFavicon(for: tab)
        updateNavigationButtons()
        if tab.id == selectedTabID {
            progressIndicator.doubleValue = 1
            progressIndicator.alphaValue = 1
            progressIndicator.isHidden = true
            progressIndicator.doubleValue = 0
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        updateNavigationButtons()
        if tab(for: webView)?.id == selectedTabID { progressIndicator.isHidden = true }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        updateNavigationButtons()
        if tab(for: webView)?.id == selectedTabID { progressIndicator.isHidden = true }
    }

    private func loadFavicon(for tab: BrowserTab) {
        guard !tab.isInternalPage, let pageURL = tab.webView.url,
              ["https", "http"].contains(pageURL.scheme?.lowercased() ?? ""),
              let requestID = tab.faviconRequestID else {
            tab.button.image = NSImage(systemSymbolName: tab.sessionEntry.kind == .search ? "magnifyingglass" : "sparkle", accessibilityDescription: "Nova page")
            return
        }
        let script = "document.querySelector('link[rel~=\\\"icon\\\"]')?.href || new URL('/favicon.ico', location.href).href"
        tab.webView.evaluateJavaScript(script) { [weak self, weak tab] result, _ in
            guard let self, let tab else { return }
            let raw = result as? String ?? pageURL.appendingPathComponent("favicon.ico").absoluteString
            guard let iconURL = URL(string: raw),
                  ["http", "https"].contains(iconURL.scheme?.lowercased() ?? ""),
                  iconURL.host != nil else { return }
            if tab.faviconURLString == iconURL.absoluteString { return }
            tab.faviconURLString = iconURL.absoluteString
            Task { [weak self, weak tab] in
                do {
                    let (data, response) = try await URLSession.shared.data(from: iconURL)
                    guard data.count <= 512_000,
                          let http = response as? HTTPURLResponse,
                          (200..<300).contains(http.statusCode),
                          let icon = NSImage(data: data) else { return }
                    icon.size = NSSize(width: 15, height: 15)
                    guard let self, let tab,
                          self.tabs.contains(where: { $0 === tab }),
                          tab.faviconRequestID == requestID else { return }
                    tab.button.image = icon
                } catch {
                    guard let self, let tab,
                          self.tabs.contains(where: { $0 === tab }),
                          tab.faviconRequestID == requestID else { return }
                    tab.button.image = NSImage(systemSymbolName: "globe", accessibilityDescription: "Website")
                }
            }
        }
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationAction: WKNavigationAction,
        decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
    ) {
        if navigationAction.shouldPerformDownload {
            decisionHandler(.download)
            return
        }
        guard let url = navigationAction.request.url else {
            decisionHandler(.cancel)
            return
        }

        let scheme = url.scheme?.lowercased() ?? ""
        if scheme == "http" || scheme == "https" {
            if navigationAction.targetFrame?.isMainFrame != false, let tab = tab(for: webView) {
                tab.isInternalPage = false
                tab.sessionEntry = SessionEntry(kind: .website, value: url.absoluteString)
                scheduleSessionSave()
            }
            decisionHandler(.allow)
        } else if scheme == "about" && url.absoluteString == "about:blank" {
            if navigationAction.targetFrame?.isMainFrame != false { tab(for: webView)?.isInternalPage = true }
            decisionHandler(.allow)
        } else {
            decisionHandler(.cancel)
        }
    }

    func webView(
        _ webView: WKWebView,
        decidePolicyFor navigationResponse: WKNavigationResponse,
        decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void
    ) {
        decisionHandler(navigationResponse.canShowMIMEType ? .allow : .download)
    }

    func webView(_ webView: WKWebView, navigationAction: WKNavigationAction, didBecome download: WKDownload) {
        trackDownload(download)
    }

    func webView(_ webView: WKWebView, navigationResponse: WKNavigationResponse, didBecome download: WKDownload) {
        trackDownload(download)
    }

    func download(
        _ download: WKDownload,
        decideDestinationUsing response: URLResponse,
        suggestedFilename: String,
        completionHandler: @escaping (URL?) -> Void
    ) {
        trackDownload(download)
        guard let item = downloads.first(where: { $0.download === download }),
              let destination = destinationURL(for: suggestedFilename) else {
            completionHandler(nil)
            return
        }
        item.filename = destination.lastPathComponent
        item.destination = destination
        item.state = .downloading
        completionHandler(destination)
    }

    func downloadDidFinish(_ download: WKDownload) {
        guard let item = downloads.first(where: { $0.download === download }) else { return }
        item.state = .complete
        item.progressObservation = nil
    }

    func download(_ download: WKDownload, didFailWithError error: Error, resumeData: Data?) {
        guard let item = downloads.first(where: { $0.download === download }) else { return }
        item.state = .failed
        item.errorMessage = error.localizedDescription
        item.progressObservation = nil
    }

    func webView(
        _ webView: WKWebView,
        createWebViewWith configuration: WKWebViewConfiguration,
        for navigationAction: WKNavigationAction,
        windowFeatures: WKWindowFeatures
    ) -> WKWebView? {
        guard navigationAction.targetFrame == nil, tabs.count < 40 else { return nil }
        return createTab().webView
    }
}
