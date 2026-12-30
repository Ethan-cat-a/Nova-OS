import AppKit
import QuartzCore
import SwiftUI
import Sparkle
import WebKit

private enum NovaOS {
    static let appName = "Vaeltrio"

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
    <title>Vaeltrio Search</title><style>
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
    </style></head><body><header><div class="top"><div class="brand"><span class="mark">V</span>Vaeltrio</div><form id="search"><span class="search-icon">⌕</span><input id="query" aria-label="Search Vaeltrio or enter a website" placeholder="Search Vaeltrio or enter a website"><button class="submit">Search</button></form></div>
    <nav aria-label="Search categories"><button type="button" data-type="all" aria-selected="true">✦ &nbsp;All</button><button type="button" data-type="images" aria-selected="false">▧ &nbsp;Images</button><button type="button" data-type="videos" aria-selected="false">▷ &nbsp;Videos</button><button type="button" data-type="news" aria-selected="false">▤ &nbsp;News</button><a class="google-overview" id="googleOverview" href="#" title="Open Google Search; an AI Overview may appear when available">✧ &nbsp;Google AI Overview ↗</a></nav></header>
    <main><p class="summary" id="summary">Searching with Vaeltrio…</p><section id="results" aria-live="polite"></section><p class="provider" id="provider"></p></main>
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
      }catch(error){if(current===sequence&&error.name!=='AbortError'){activeRequest=null;summary.textContent='Search unavailable';status('Vaeltrio Search could not connect. Check your internet connection and try again.')}}}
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
    var accent = NSColor.systemIndigo { didSet { if oldValue != accent { needsDisplay = true } } }
    private var hovering = false { didSet { if oldValue != hovering { needsDisplay = true } } }
    var hover: (() -> Void)?
    private var tracking: NSTrackingArea?
    private var hoverWork: DispatchWorkItem?
    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking { removeTrackingArea(tracking) }
        let area = NSTrackingArea(rect: .zero, options: [.activeInKeyWindow, .inVisibleRect, .mouseEnteredAndExited], owner: self)
        addTrackingArea(area)
        tracking = area
    }
    override func mouseEntered(with event: NSEvent) {
        hovering = true
        hoverWork?.cancel()
        guard UserDefaults.standard.bool(forKey: Velocity.preloadKey) else { return }
        let work = DispatchWorkItem { [weak self] in
            guard let self, let window = self.window, window.isKeyWindow,
                  self.visibleRect.contains(self.convert(window.mouseLocationOutsideOfEventStream, from: nil)) else { return }
            self.hover?()
        }
        hoverWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5, execute: work)
    }
    override func mouseExited(with event: NSEvent) { hovering = false; hoverWork?.cancel() }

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
        didSet {
            guard oldValue != isActiveTab else { return }
            if window?.isVisible == true && !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion {
                let transition = CATransition()
                transition.type = .fade
                transition.duration = 0.14
                layer?.add(transition, forKey: "selection")
            }
            needsDisplay = true
        }
    }

    override func viewDidChangeEffectiveAppearance() {
        super.viewDidChangeEffectiveAppearance()
        needsDisplay = true
    }

    override func draw(_ dirtyRect: NSRect) {
        super.draw(dirtyRect)
        let shape = NSBezierPath(roundedRect: bounds.insetBy(dx: 1, dy: 1), xRadius: 12, yRadius: 12)
        if isActiveTab {
            NSGradient(starting: accent.withAlphaComponent(0.24),
                       ending: accent.withAlphaComponent(0.07))?.draw(in: shape, angle: 12)
            accent.withAlphaComponent(0.40).setStroke()
            shape.lineWidth = 1
            shape.stroke()
            accent.setFill()
            NSBezierPath(roundedRect: NSRect(x: bounds.midX - 10, y: 2, width: 20, height: 2),
                         xRadius: 1, yRadius: 1).fill()
        } else if hovering {
            NSColor.labelColor.withAlphaComponent(0.075).setFill()
            shape.fill()
        }
    }
}

@MainActor
private final class BrowserTab {
    let id: UUID
    var loadedView: WKWebView?
    var webView: WKWebView {
        guard let loadedView else { preconditionFailure("Load a tab before using its web view") }
        return loadedView
    }
    var visitID: UUID?
    var pageURL: URL? {
        loadedView?.url ?? (sessionEntry.kind == .website ? sessionEntry.value.flatMap(URL.init(string:)) : nil)
    }
    let button: NSButton
    let closeButton: NSButton
    let itemView: FrostTabStackView
    var progressObservation: NSKeyValueObservation?
    var titleObservation: NSKeyValueObservation?
    var isInternalPage = false
    var hasLoaded = false
    var idleSince = Date()
    var sleepState: Any?
    var sleepingTitle: String?
    var descriptionPreview: String?
    var lastAccent: NSColor?
    var isSleeping: Bool { sleepState != nil }
    var sessionEntry: SessionEntry
    var group: String?
    var pendingHighlight: UUID?
    var resumeAddress: String?
    var homeReading: ReadingMark?
    var homeTicket: UUID?
    var dashboardStale = false
    var refreshingHome: UUID?
    var isPinned = false
    var faviconURLString: String?
    var faviconRequestID: UUID?

    init(id: UUID, button: NSButton, closeButton: NSButton, itemView: FrostTabStackView, sessionEntry: SessionEntry) {
        self.id = id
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
    var color: String? = nil
    var visitedAt: Date
}

private struct AddressSuggestion {
    var title: String
    var detail: String
    var icon: String
    var sessionEntry: SessionEntry
    var tabID: UUID? = nil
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
    private var strip: NSVisualEffectView!
    private var scrollTabs: NSScrollView!
    private var horizontal: [NSLayoutConstraint] = []
    private var vertical: [NSLayoutConstraint] = []
    private var sidebarWidth: NSLayoutConstraint!
    private var canvas: ResearchCanvas?
    private var researchHost: NSView?
    private var focusMode = false
    private var focusHidden: [NSView] = []
    private var focusConstraints: [NSLayoutConstraint] = []
    private var layoutButton: NSButton!
    private var performanceButton: NSButton!
    private var addressSurface: NSView!
    private let velocityPanel = VelocityPanel()
    private var sleepTimer: Timer?
    private var wakeTimer: Timer?
    private var phoneButton: NSButton!
    private let shortcutIcons = NSCache<NSString, NSString>()
    private var saveScheduledTabs: (FlowState) -> Bool = {
        FlowStore.save($0, fileURL: FlowStore.applicationSupportURL)
    }
    private var dashboardPhoto: (id: UUID, data: String)?
    private var layoutMode = UserDefaults.standard.integer(forKey: Velocity.layoutKey)
    private var lastPreload = Date.distantPast
    private let split = LiveSplit()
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
    private var highlightedSuggestion: Int?
    private var addressSuggestionEntries: [String: AddressSuggestion] = [:]
    private var tabs: [BrowserTab] = []
    private let desktopBridge = DesktopBridge()
    private let essentials = EssentialsUI()
    private let assistant = CaelvyrSidebar()
    private var assistantWidth: NSLayoutConstraint!
    private var selectedTabID: UUID? {
        didSet { if oldValue != selectedTabID { assistant.reset(); desktopBridge.invalidate(); essentials.invalidatePage() } }
    }
    private var updaterController: SPUStandardUpdaterController!
    private var recentSearches: [SearchKey: CachedSearch] = [:]
    private var bookmarks: [Bookmark] = []
    private var history: [HistoryEntry] = []
    private var downloads: [BrowserDownload] = []
    private var pendingSessionSave: DispatchWorkItem?
    private var orbitPalette: OrbitCommandPaletteController?
    private var orbitFinder: OrbitFindController?
    private struct ClosedTab {
        let entry: SessionEntry
        let state: Any?
        let pinned: Bool
        let visitID: UUID?
    }
    private let ghost = GhostPreview()
    private let continuity = ContinuityStore()
    private var continuityEnabled = !UserDefaults.standard.bool(forKey: ReadingTracker.disabledKey)
    private var trees: [UUID: DiscoveryTree] = [:]
    private let intelligence = Intelligence()
    private var intelligenceButton: NSButton!
    private var treeButton: NSButton!
    private var recentlyClosedTabs: [ClosedTab] = []
    private var recentlyClosedBySpace: [UUID: [ClosedTab]] = [:]
    private var hasShownSpaceSaveFailure = false
    private var flowState = FlowState.fresh()
    private var savedTrails: [FlowTrail] = []
    private var spacesMenu: NSMenu!
    private var flowGallery = FlowGalleryController()
    private var flowTrailsController = FlowTrailsController()
    private var flowCompareController = FlowCompareController()
    private var flowReader = FlowReaderController()
    private let dimension = DimensionController()
    private var protectionButton: NSButton!
    private let blocker = ContentBlocker.shared

    private var pendingAgentURL: URL?
    private var agentReady = false

    func application(_ application: NSApplication, open urls: [URL]) {
        guard let url = urls.first, url.scheme == "vaeltrio-agent" else { return }
        guard agentReady else { pendingAgentURL = url; return }
        window.makeKeyAndOrderFront(nil)
        desktopBridge.agentRequest(url) { [weak self] query in
            guard let self else { return nil }
            guard self.tabs.count < 40 else {
                self.showFlowAlert("Space tab limit", detail: "Close a tab before asking Caelvyr to search.")
                return nil
            }
            return self.createTab(entry: SessionEntry(kind: .search, value: query)).webView
        }
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        blocker.start { [weak self] in self?.finishLaunch() }
    }

    private func finishLaunch() {
        updaterController = SPUStandardUpdaterController(
            startingUpdater: true,
            updaterDelegate: nil,
            userDriverDelegate: nil
        )
        loadBookmarks()
        loadHistory()
        savedTrails = FlowTrailStore.load(fileURL: FlowTrailStore.applicationSupportURL)
        configureMenu()
        createWindow()
        blocker.changed = { [weak self] in self?.refreshProtection() }
        refreshProtection()
        split.didResize = { [weak self] in self?.scheduleSessionSave() }
        continuity.directory = ContinuityStore.location
        shortcutIcons.countLimit = 128
        restoreSession()
        wakeDueTabs()
        NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(checkWakeTimes(_:)),
                                                         name: NSWorkspace.didWakeNotification, object: nil)
        NotificationCenter.default.addObserver(self, selector: #selector(checkWakeTimes(_:)),
                                               name: .NSSystemClockDidChange, object: nil)
        desktopBridge.page = { [weak self] in self?.selectedTab?.loadedView }
        desktopBridge.start()
        agentReady = true
        if let url = pendingAgentURL {
            pendingAgentURL = nil
            DispatchQueue.main.async { self.application(NSApp, open: [url]) }
        }
        sleepTimer = Timer.scheduledTimer(timeInterval: 60, target: self, selector: #selector(sleepIdle), userInfo: nil, repeats: true)
        sleepTimer?.tolerance = 10
        intelligence.source = { [weak self] in self?.selectedTab?.loadedView }
        intelligence.open = { [weak self] url in
            guard let self, ["https", "http"].contains(url.scheme?.lowercased() ?? "") else { return }
            self.openBranch(url, parent: nil)
            self.window.makeKeyAndOrderFront(nil)
        }
        intelligence.badge = { [weak self] count in
            self?.intelligenceButton.image = NSImage(systemSymbolName: count > 0 ? "bell.badge.fill" : "brain", accessibilityDescription: "Vaeltrio Intelligence")
            self?.intelligenceButton.contentTintColor = count > 0 ? .systemOrange : .systemIndigo
            self?.intelligenceButton.toolTip = count > 0 ? "Watchlist · \(count) changed" : "Memory Map, Study Mode and Watchlist · ⇧⌘I"
        }
        syncVisits()
        intelligence.start()
        ghost.openBeside = { [weak self] url, source in
            self?.openPeekBeside(url, source: source)
        }
        ghost.install(in: window, source: { [weak self] in self?.selectedTab?.loadedView }) { [weak self] url in
            self?.openBranch(url, parent: self?.selectedTab?.visitID)
        }
    }

    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        guard canvas?.flush() != false else {
            canvas?.show()
            showFlowAlert("Couldn’t save Research Canvas", detail: "Export your notes or free disk space before quitting.")
            return .terminateCancel
        }
        return .terminateNow
    }

    func applicationWillTerminate(_ notification: Notification) {
        wakeTimer?.invalidate()
        canvas?.end()
        saveSession()
        continuity.flush()
        split.close()
        ghost.dismiss()
        intelligence.stop()
        desktopBridge.stop()
        dimension.close()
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

        tabBar = VelocityStack()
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
        strip = tabStrip
        scrollTabs = tabScrollView
        tabBar.translatesAutoresizingMaskIntoConstraints = false
        tabScrollView.documentView = tabBar
        NSLayoutConstraint.activate([
            tabScrollView.leadingAnchor.constraint(equalTo: tabStrip.leadingAnchor, constant: 4),
            tabScrollView.trailingAnchor.constraint(equalTo: tabStrip.trailingAnchor, constant: -4),
            tabScrollView.topAnchor.constraint(equalTo: tabStrip.topAnchor, constant: 3),
            tabScrollView.bottomAnchor.constraint(equalTo: tabStrip.bottomAnchor, constant: -3)
        ])

        let navigationBar = makeNavigationBar()
        navigationBar.translatesAutoresizingMaskIntoConstraints = false
        let chrome = NSVisualEffectView()
        chrome.material = .headerView
        chrome.blendingMode = .withinWindow
        chrome.state = .followsWindowActiveState
        chrome.translatesAutoresizingMaskIntoConstraints = false
        chrome.wantsLayer = true
        chrome.layer?.cornerRadius = 20
        chrome.layer?.cornerCurve = .continuous
        chrome.layer?.masksToBounds = true
        chrome.layer?.borderWidth = 0.75
        chrome.layer?.borderColor = NSColor.secondaryLabelColor.withAlphaComponent(0.20).cgColor
        chrome.addSubview(navigationBar)
        NSLayoutConstraint.activate([
            navigationBar.leadingAnchor.constraint(equalTo: chrome.leadingAnchor),
            navigationBar.trailingAnchor.constraint(equalTo: chrome.trailingAnchor),
            navigationBar.topAnchor.constraint(equalTo: chrome.topAnchor),
            navigationBar.bottomAnchor.constraint(equalTo: chrome.bottomAnchor),
            navigationBar.heightAnchor.constraint(equalToConstant: 48)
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
        container.addSubview(tabStrip)
        container.addSubview(contentHost)
        container.addSubview(assistant)
        assistant.currentPage = { [weak self] in self?.selectedTab?.loadedView }
        assistant.closePanel = { [weak self] in self?.toggleAssistant() }
        assistantWidth = assistant.widthAnchor.constraint(equalToConstant: 0)
        container.addSubview(chrome)
        container.addSubview(progressIndicator)
        window.contentView = container
        NSLayoutConstraint.activate([
            chrome.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 9),
            chrome.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -9),
            tabStrip.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            assistantWidth,
            assistant.topAnchor.constraint(equalTo: chrome.bottomAnchor, constant: 7),
            assistant.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            assistant.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            contentHost.trailingAnchor.constraint(equalTo: assistant.leadingAnchor),
            contentHost.topAnchor.constraint(equalTo: chrome.bottomAnchor, constant: 7),
            contentHost.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            progressIndicator.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            progressIndicator.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            progressIndicator.topAnchor.constraint(equalTo: chrome.bottomAnchor, constant: 7),
            progressIndicator.heightAnchor.constraint(equalToConstant: 2)
        ])

        sidebarWidth = tabStrip.widthAnchor.constraint(equalToConstant: 240)
        horizontal = [
            tabStrip.topAnchor.constraint(equalTo: container.topAnchor),
            tabStrip.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            tabStrip.heightAnchor.constraint(equalToConstant: 52),
            chrome.topAnchor.constraint(equalTo: tabStrip.bottomAnchor),
            contentHost.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            tabBar.heightAnchor.constraint(equalTo: tabScrollView.contentView.heightAnchor)
        ]
        vertical = [
            chrome.topAnchor.constraint(equalTo: container.topAnchor, constant: 6),
            tabStrip.topAnchor.constraint(equalTo: chrome.bottomAnchor),
            tabStrip.bottomAnchor.constraint(equalTo: container.bottomAnchor),
            sidebarWidth,
            contentHost.leadingAnchor.constraint(equalTo: tabStrip.trailingAnchor),
            tabBar.widthAnchor.constraint(equalTo: tabScrollView.contentView.widthAnchor)
        ]
        focusConstraints = [
            chrome.topAnchor.constraint(equalTo:container.topAnchor, constant: 6),
            contentHost.leadingAnchor.constraint(equalTo:container.leadingAnchor),
            tabStrip.topAnchor.constraint(equalTo:container.topAnchor),
            tabStrip.trailingAnchor.constraint(equalTo:container.trailingAnchor),
            tabStrip.heightAnchor.constraint(equalToConstant:52),
            tabBar.heightAnchor.constraint(equalTo:tabScrollView.contentView.heightAnchor)
        ]
        applyLayout()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func makeNavigationBar() -> NSStackView {
        backButton = makeSymbolButton("chevron.backward", tooltip: "Back", action: #selector(goBack))
        forwardButton = makeSymbolButton("chevron.forward", tooltip: "Forward", action: #selector(goForward))
        reloadButton = makeSymbolButton("arrow.clockwise", tooltip: "Reload", action: #selector(reloadPage))
        let homeButton = makeSymbolButton("house", tooltip: "Vaeltrio Home", action: #selector(openHome))

        addressField = NSSearchField()
        addressField.translatesAutoresizingMaskIntoConstraints = false
        addressField.placeholderString = "Search Vaeltrio or enter a website"
        addressField.sendsWholeSearchString = true
        addressField.target = self
        addressField.action = #selector(navigateFromAddressField(_:))
        addressField.delegate = self
        addressField.focusRingType = .default
        addressField.font = NSFont.systemFont(ofSize: 13.5, weight: .medium)
        addressField.toolTip = "Search Vaeltrio or enter a website address"
        addressField.isBordered = false
        addressField.drawsBackground = false
        addressField.maximumRecents = 12
        addressField.recentsAutosaveName = "NovaOS.AddressSearches"
        addressField.recentSearches = Array(history.filter { $0.sessionEntry.kind == .search }.prefix(12).compactMap { $0.sessionEntry.value })
        bookmarkButton = makeSymbolButton("star", tooltip: "Bookmark this page", action: #selector(toggleCurrentBookmark))
        bookmarkButton.isEnabled = false
        downloadsButton = makeSymbolButton("arrow.down.circle", tooltip: "Downloads", action: #selector(showDownloadsMenu(_:)))
        let commandButton = makeSymbolButton("sparkle.magnifyingglass", tooltip: "Vaeltrio Command Center  ·  ⌘K", action: #selector(showOrbitPalette))
        configureAddressSuggestions()
        let addressContainer = NSVisualEffectView()
        addressSurface = addressContainer
        addressContainer.material = .contentBackground
        addressContainer.blendingMode = .withinWindow
        addressContainer.state = .followsWindowActiveState
        addressContainer.translatesAutoresizingMaskIntoConstraints = false
        addressContainer.wantsLayer = true
        addressContainer.layer?.cornerRadius = 13
        addressContainer.layer?.masksToBounds = true
        addressContainer.addSubview(addressField)
        protectionButton = makeSymbolButton("shield", tooltip: "Ad and tracker blocking", action: #selector(showProtection))
        phoneButton = makeSymbolButton("qrcode", tooltip: "Send to Phone", action: #selector(sendToPhone))
        phoneButton.isEnabled = false
        addressContainer.addSubview(phoneButton)
        addressContainer.addSubview(protectionButton)
        addressContainer.addSubview(bookmarkButton)
        NSLayoutConstraint.activate([
            addressContainer.heightAnchor.constraint(equalToConstant: 32),
            addressField.leadingAnchor.constraint(equalTo: addressContainer.leadingAnchor, constant: 8),
            addressField.trailingAnchor.constraint(equalTo: phoneButton.leadingAnchor, constant: -4),
            phoneButton.trailingAnchor.constraint(equalTo: protectionButton.leadingAnchor),
            phoneButton.centerYAnchor.constraint(equalTo: addressContainer.centerYAnchor),
            protectionButton.trailingAnchor.constraint(equalTo: bookmarkButton.leadingAnchor),
            protectionButton.centerYAnchor.constraint(equalTo: addressContainer.centerYAnchor),
            addressField.centerYAnchor.constraint(equalTo: addressContainer.centerYAnchor),
            addressField.heightAnchor.constraint(equalToConstant: 23),
            bookmarkButton.trailingAnchor.constraint(equalTo: addressContainer.trailingAnchor, constant: -4),
            bookmarkButton.centerYAnchor.constraint(equalTo: addressContainer.centerYAnchor)
        ])

        let caelvyr = makeSymbolButton("sparkles", tooltip: "Ask Caelvyr · ⌘J", action: #selector(toggleAssistant))
        caelvyr.contentTintColor = .systemIndigo
        intelligenceButton = makeSymbolButton("brain", tooltip: "Intelligence", action: #selector(showIntelligence))
        treeButton = makeSymbolButton("arrow.triangle.branch", tooltip: "Rabbit Holes  ·  ⌘⇧H", action: #selector(showTree))
        treeButton.contentTintColor = .systemIndigo
        layoutButton = makeSymbolButton("sidebar.left", tooltip: "Cycle tab layouts · ⇧⌘B", action: #selector(cycleLayout))
        performanceButton = makeSymbolButton("speedometer", tooltip: "Performance · ⇧⌘P", action: #selector(showPerformance))
        let brand = NSTextField(labelWithString: "Vaeltrio")
        brand.font = NSFont.systemFont(ofSize: 11, weight: .bold)
        brand.textColor = .secondaryLabelColor
        brand.setContentHuggingPriority(.required, for: .horizontal)

        focusHidden = [brand,homeButton,caelvyr,intelligenceButton,treeButton,performanceButton,downloadsButton]
        let bar = NSStackView(views: [layoutButton, brand, backButton, forwardButton, reloadButton, homeButton, addressContainer, caelvyr, intelligenceButton, treeButton, commandButton, performanceButton, downloadsButton])
        bar.orientation = .horizontal
        bar.alignment = .centerY
        bar.distribution = .fill
        bar.spacing = 5
        bar.edgeInsets = NSEdgeInsets(top: 5, left: 9, bottom: 5, right: 9)
        addressContainer.setContentHuggingPriority(.defaultLow, for: .horizontal)
        addressContainer.setContentCompressionResistancePriority(.defaultLow, for: .horizontal)
        return bar
    }

    @objc private func toggleAssistant() {
        if focusMode { toggleFocusMode() }
        closeResearch()
        let open = assistant.isHidden
        assistantWidth.constant = open ? 318 : 0
        if open { assistant.preparePanel() }
        assistant.isHidden = !open
        if !open { assistant.reset() }
    }

    @objc private func explainSelection() {
        if assistant.isHidden { toggleAssistant() }
        assistant.capture(selection: true)
    }

    private func configureAddressSuggestions() {
        let controller = NSViewController()
        let container = NSView()
        let stack = NSStackView()
        stack.orientation = .vertical
        stack.alignment = .width
        stack.distribution = .fill
        stack.spacing = 4
        stack.edgeInsets = NSEdgeInsets(top: 7, left: 7, bottom: 7, right: 7)
        stack.translatesAutoresizingMaskIntoConstraints = false
        container.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: container.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: container.trailingAnchor),
            stack.topAnchor.constraint(equalTo: container.topAnchor),
            stack.bottomAnchor.constraint(equalTo: container.bottomAnchor)
        ])
        controller.view = container
        controller.preferredContentSize = NSSize(width: 430, height: 12)

        addressSuggestionStack = stack
        addressPopover = NSPopover()
        addressPopover.behavior = .transient
        addressPopover.animates = false
        addressPopover.contentViewController = controller
    }

    private func addressSuggestions(for rawInput: String) -> [AddressSuggestion] {
        let input = rawInput.trimmingCharacters(in: .whitespacesAndNewlines)
        let needle = input.lowercased()
        var suggestions: [AddressSuggestion] = []

        if !input.isEmpty, let destination = NovaNavigation.resolve(input), case .search = destination {
            suggestions.append(AddressSuggestion(
                title: "Search Vaeltrio for “\(input)”",
                detail: "Search the web with Vaeltrio",
                icon: "magnifyingglass",
                sessionEntry: SessionEntry(kind: .search, value: input)
            ))
        }

        if !input.isEmpty {
            for tab in tabs where tab.id != selectedTabID && suggestions.count < 4 {
                let title = tab.loadedView?.title ?? tab.sleepingTitle ?? tab.button.title
                guard let value = tab.sessionEntry.value,
                      FlowOmniRank.score(title: title, detail: value, query: input) > 0 else { continue }
                suggestions.append(AddressSuggestion(title: "Switch to " + title, detail: value,
                    icon: "square.on.square", sessionEntry: tab.sessionEntry, tabID: tab.id))
            }
        }
        // Keep just the visible rows. Earlier entries win ties and an open tab
        // takes precedence over the same URL from history or a bookmark.
        var rows = [(score: Int, row: AddressSuggestion)]()
        func offer(_ score: Int, _ suggestion: @autoclosure () -> AddressSuggestion) {
            if rows.count == 7 && score <= rows[6].score { return }
            let row = suggestion()
            if let index = rows.firstIndex(where: {
                $0.row.sessionEntry.kind == row.sessionEntry.kind && $0.row.sessionEntry.value == row.sessionEntry.value
            }) {
                guard score > rows[index].score else { return }
                rows.remove(at: index)
            }
            let index = rows.firstIndex { $0.score < score } ?? rows.count
            rows.insert((score, row), at: index)
            if rows.count > 7 { rows.removeLast() }
        }
        for row in suggestions { offer(row.tabID == nil ? 600 : 500, row) }
        for item in history {
            if input.isEmpty && rows.count == 7 { break }
            guard let value = item.sessionEntry.value else { continue }
            let score = FlowOmniRank.score(title: item.title, detail: value, foldedQuery: needle)
            if score > 0 {
                offer(score, AddressSuggestion(title: item.title, detail: value,
                    icon: item.sessionEntry.kind == .search ? "magnifyingglass" : "clock",
                    sessionEntry: item.sessionEntry))
            }
        }
        for bookmark in bookmarks {
            if input.isEmpty && rows.count == 7 { break }
            let score = FlowOmniRank.score(title: bookmark.title, detail: bookmark.url, foldedQuery: needle)
            if score > 0 {
                offer(input.isEmpty ? score : score + 10, AddressSuggestion(title: bookmark.title,
                    detail: bookmark.url, icon: "star.fill", sessionEntry: SessionEntry(kind: .website, value: bookmark.url)))
            }
        }
        return rows.map(\.row)
    }

    private func refreshAddressSuggestions(for rawInput: String) {
        guard addressPopover != nil, addressSuggestionStack != nil else { return }
        let suggestions = addressSuggestions(for: rawInput)
        addressSuggestionStack.arrangedSubviews.forEach { view in
            addressSuggestionStack.removeArrangedSubview(view)
            view.removeFromSuperview()
        }
        highlightedSuggestion = nil
        addressSuggestionEntries.removeAll()

        guard !suggestions.isEmpty, window != nil else {
            if addressPopover.isShown { addressPopover.performClose(nil) }
            return
        }

        for suggestion in suggestions {
            let button = NSButton(title: suggestion.title, target: self, action: #selector(selectAddressSuggestion(_:)))
            button.identifier = NSUserInterfaceItemIdentifier(UUID().uuidString)
            button.image = NSImage(systemSymbolName: suggestion.icon, accessibilityDescription: suggestion.title)
            button.imagePosition = .imageLeading
            button.alignment = .left
            button.bezelStyle = .recessed
            button.isBordered = false
            button.font = NSFont.systemFont(ofSize: 12, weight: .medium)
            button.contentTintColor = .labelColor
            button.lineBreakMode = .byTruncatingTail
            button.toolTip = suggestion.detail
            button.translatesAutoresizingMaskIntoConstraints = false
            button.heightAnchor.constraint(equalToConstant: 34).isActive = true
            addressSuggestionStack.addArrangedSubview(button)
            addressSuggestionEntries[button.identifier!.rawValue] = suggestion
        }

        let height = CGFloat(suggestions.count * 38 + 14)
        addressPopover.contentViewController?.preferredContentSize = NSSize(width: 430, height: height)
        if !addressPopover.isShown {
            addressPopover.show(relativeTo: addressField.bounds, of: addressField, preferredEdge: .maxY)
        }
    }

    func controlTextDidChange(_ notification: Notification) {
        guard let field = notification.object as? NSSearchField, field === addressField else { return }
        refreshAddressSuggestions(for: addressField.stringValue)
    }

    func control(_ control: NSControl, textView: NSTextView, doCommandBy commandSelector: Selector) -> Bool {
        guard control === addressField, addressPopover.isShown, !textView.hasMarkedText() else { return false }
        let rows = addressSuggestionStack.arrangedSubviews.compactMap { $0 as? NSButton }
        guard !rows.isEmpty else { return false }
        switch commandSelector {
        case #selector(NSResponder.moveUp(_:)):
            highlightedSuggestion = ((highlightedSuggestion ?? 0) + rows.count - 1) % rows.count
        case #selector(NSResponder.moveDown(_:)):
            highlightedSuggestion = ((highlightedSuggestion ?? -1) + 1) % rows.count
        case #selector(NSResponder.cancelOperation(_:)):
            addressPopover.performClose(nil)
            return true
        case #selector(NSResponder.insertNewline(_:)):
            guard let index = highlightedSuggestion, rows.indices.contains(index) else { return false }
            selectAddressSuggestion(rows[index])
            return true
        default: return false
        }
        for (index, row) in rows.enumerated() {
            row.wantsLayer = true
            row.layer?.cornerRadius = 7
            row.layer?.backgroundColor = highlightedSuggestion == index ? activeAccent.withAlphaComponent(0.18).cgColor : nil
        }
        return true
    }

    @objc private func selectAddressSuggestion(_ sender: NSButton) {
        guard let identifier = sender.identifier?.rawValue,
              let entry = addressSuggestionEntries[identifier], let tab = selectedTab else { return }
        addressPopover.performClose(nil)
        window.makeFirstResponder(nil)
        if let id = entry.tabID, let existing = tabs.first(where: { $0.id == id }) {
            selectTab(existing)
        } else { openSessionEntry(entry.sessionEntry, in: tab) }
    }


    // MARK: - Vaeltrio Flow — Spaces

    private func snapshotCurrentSpace() {
        guard let index = flowState.spaces.firstIndex(where: { $0.id == flowState.activeSpaceID }),
              !tabs.isEmpty else { return }
        flowState.spaces[index].tabs = tabs.map { tab in
            FlowTabState(id: tab.id,
                         kind: tab.sessionEntry.kind.rawValue,
                         value: tab.sessionEntry.value,
                         title: tab.loadedView?.title ?? tab.button.title,
                         pinned: tab.isPinned, group: tab.group)
        }
        flowState.spaces[index].selectedTabID = selectedTabID
        flowState.spaces[index].split = split.layout.map {
            FlowSplit(left: $0.left, right: $0.right, fraction: $0.fraction)
        }
    }

    private func restoreFlowTabs(_ space: FlowSpaceState) {
        pendingSessionSave?.cancel()
        continuity.activate(space.id)
        let layout = appearance(for: space).layout
        if layoutMode != layout {
            layoutMode = layout
            applyLayout()
        }
        for snapshot in FlowOrder.pinnedFirst(space.tabs) {
            let kind = SessionEntry.Kind(rawValue: snapshot.kind) ?? .home
            let entry = SessionEntry(kind: kind, value: snapshot.value)
            let tab = createTab(entry: entry, select: false, loadImmediately: false,
                                id: snapshot.id, pinned: snapshot.pinned)
            tab.resumeAddress = kind == .website ? snapshot.value : nil
            tab.group = snapshot.group
            if snapshot.group != nil { sizeTab(tab) }
            if !snapshot.title.isEmpty { tab.button.title = String(snapshot.title.prefix(30)) }
        }
        if tabs.isEmpty { _ = createTab(select: false, loadImmediately: false) }
        clearSingletonGroups()
        let restored = tabs.first(where: { $0.id == space.selectedTabID }) ?? tabs[0]
        if let pair = space.split, let left = tabs.first(where: { $0.id == pair.left }),
           let right = tabs.first(where: { $0.id == pair.right }), left !== right,
           restored === left || restored === right {
            window.contentView?.layoutSubtreeIfNeeded()
            beginSplit(left, right, restoring: pair)
        }
        selectTab(restored)
        scheduleSessionSave()
    }

    private func switchToSpace(_ spaceID: UUID, saveCurrent: Bool = true) {
        guard flowState.spaces.contains(where: { $0.id == spaceID }),
              flowState.activeSpaceID != spaceID else { return }
        if saveCurrent, canvas?.flush() == false {
            canvas?.show()
            return
        }
        closeResearch()
        canvas?.end()
        canvas = nil
        if saveCurrent {
            snapshotCurrentSpace()
            captureCheckpoint(.automatic)
        }
        split.close()
        dimension.close()
        // Preserve closed-tab recovery within the owning Space, never leak it to another.
        if saveCurrent { recentlyClosedBySpace[flowState.activeSpaceID] = recentlyClosedTabs }
        pendingSessionSave?.cancel()
        let previous = tabs
        tabs.removeAll()
        selectedTabID = nil
        for tab in previous {
            tab.loadedView?.stopLoading()
            tab.loadedView?.navigationDelegate = nil
            tab.loadedView?.uiDelegate = nil
            tab.progressObservation = nil
            tab.titleObservation = nil
            tabBar.removeArrangedSubview(tab.itemView)
            tab.itemView.removeFromSuperview()
        }
        contentHost.subviews.forEach { $0.removeFromSuperview() }
        dashboardPhoto = nil
        flowState.activeSpaceID = spaceID
        recentlyClosedTabs = recentlyClosedBySpace.removeValue(forKey: spaceID) ?? []
        if let space = flowState.activeSpace { restoreFlowTabs(space) }
        persistFlowState()
    }

    @objc private func selectSpaceFromMenu(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let id = UUID(uuidString: raw) else { return }
        switchToSpace(id)
    }

    @objc private func addSpace() {
        guard flowState.spaces.count < 8 else {
            showFlowAlert("Maximum Spaces reached", detail: "You can create up to eight spaces.")
            return
        }
        guard let name = promptFlowName(title: "New Space", current: "My Space") else { return }
        let next = FlowSpaceState(name: name)
        flowState.spaces.append(next)
        switchToSpace(next.id)
    }

    @objc private func renameSpace() {
        guard let idx = flowState.spaces.firstIndex(where: { $0.id == flowState.activeSpaceID }),
              let name = promptFlowName(title: "Rename Space", current: flowState.spaces[idx].name) else { return }
        flowState.spaces[idx].name = name
        canvas?.rename(name)
        refreshDashboards()
        persistFlowState()
    }

    @objc private func removeSpace() {
        guard flowState.spaces.count > 1,
              let index = flowState.spaces.firstIndex(where: { $0.id == flowState.activeSpaceID }) else { return }
        let alert = NSAlert()
        alert.messageText = "Delete “\(flowState.spaces[index].name)”?"
        alert.informativeText = "The tabs will close and this Space’s research canvas and notes will be deleted. This cannot be undone."
        alert.addButton(withTitle: "Delete Space")
        alert.addButton(withTitle: "Cancel")
        alert.alertStyle = .warning
        guard alert.runModal() == .alertFirstButtonReturn else { return }
        let replacement = flowState.spaces.first { $0.id != flowState.activeSpaceID }!.id
        let removedID = flowState.activeSpaceID
        do { try continuity.clear(space: removedID) }
        catch { return showFlowAlert("Couldn’t remove this Space", detail: "Its saved checkpoints could not be deleted.") }
        if let url = ResearchCanvas.location(removedID), FileManager.default.fileExists(atPath:url.path) {
            do { try FileManager.default.removeItem(at:url) }
            catch { return showFlowAlert("Couldn’t remove this Space",detail:"Its research canvas could not be deleted.") }
        }
        if let photo = SpaceHome.photoURL(removedID) { try? FileManager.default.removeItem(at: photo) }
        flowState.spaces.remove(at: index)
        recentlyClosedBySpace.removeValue(forKey: removedID)
        trees.removeValue(forKey: removedID)
        switchToSpace(replacement, saveCurrent: false)
    }

    @objc private func saveCurrentSpaceAsTrail() {
        snapshotCurrentSpace()
        guard let space = flowState.activeSpace, !space.tabs.isEmpty else { return }
        guard savedTrails.count < 40 else {
            showFlowAlert("Trail library is full", detail: "Vaeltrio can save up to 40 Trails. Delete one before saving another.")
            return
        }
        guard let name = promptFlowName(title: "Save Space as Trail", current: "\(space.name) Trail") else { return }
        let trail = FlowTrail(name: name, tabs: space.tabs, selectedTabID: space.selectedTabID)
        guard trail.normalized() != nil else {
            showFlowAlert("Couldn't save Trail", detail: "This Space does not contain any pages that can be saved.")
            return
        }
        savedTrails.insert(trail, at: 0)
        guard FlowTrailStore.save(savedTrails, fileURL: FlowTrailStore.applicationSupportURL) else {
            savedTrails.removeAll { $0.id == trail.id }
            showFlowAlert("Couldn't save Trail", detail: "Vaeltrio could not write the Trail to Application Support.")
            return
        }
        showFlowAlert("Trail saved", detail: "\(name) is saved on this Mac with \(space.tabs.count) tabs. Open Vaeltrio Trails to add the pages back to a Space.")
    }

    @objc private func showSavedTrails() {
        flowTrailsController.show(trails: savedTrails, onOpen: { [weak self] id in
            self?.addTrailToCurrentSpace(id)
        }, onDelete: { [weak self] id in
            self?.confirmDeleteTrail(id)
        })
    }

    private func addTrailToCurrentSpace(_ id: UUID) {
        guard let trail = savedTrails.first(where: { $0.id == id }) else { return }
        guard tabs.count + trail.tabs.count <= 40 else {
            showFlowAlert("Not enough room in this Space", detail: "Close some tabs or switch to a Space with room before adding this Trail.")
            showSavedTrails()
            return
        }
        var restoredTabs: [UUID: BrowserTab] = [:]
        for snapshot in FlowOrder.pinnedFirst(trail.tabs) {
            let kind = SessionEntry.Kind(rawValue: snapshot.kind) ?? .home
            let tab = createTab(
                entry: SessionEntry(kind: kind, value: snapshot.value),
                select: false, loadImmediately: false, pinned: snapshot.pinned
            )
            if !snapshot.title.isEmpty { tab.button.title = String(snapshot.title.prefix(30)) }
            restoredTabs[snapshot.id] = tab
        }
        if let selectedTab = trail.selectedTabID.flatMap({ restoredTabs[$0] })
            ?? restoredTabs.values.first {
            selectTab(selectedTab)
        }
        window.makeKeyAndOrderFront(nil)
        scheduleSessionSave()
    }

    private func confirmDeleteTrail(_ id: UUID) {
        guard let trail = savedTrails.first(where: { $0.id == id }) else { return }
        let alert = NSAlert()
        alert.messageText = "Delete “\(trail.name)”?"
        alert.informativeText = "This removes the saved Trail from this Mac. Open tabs are not affected."
        alert.addButton(withTitle: "Delete Trail")
        alert.addButton(withTitle: "Cancel")
        alert.alertStyle = .warning
        guard alert.runModal() == .alertFirstButtonReturn else {
            showSavedTrails()
            return
        }
        let previous = savedTrails
        savedTrails.removeAll { $0.id == id }
        guard FlowTrailStore.save(savedTrails, fileURL: FlowTrailStore.applicationSupportURL) else {
            savedTrails = previous
            showFlowAlert("Couldn't delete Trail", detail: "Vaeltrio could not update the Trail library on disk.")
            return
        }
        showSavedTrails()
    }

    @objc private func showComparePages() {
        let pages = tabs.compactMap { tab -> FlowCompareItem? in
            guard !tab.isInternalPage, let url = tab.pageURL,
                  ["http", "https"].contains(url.scheme?.lowercased() ?? "") else { return nil }
            let title = tab.loadedView?.title?.trimmingCharacters(in: .whitespacesAndNewlines)
            return FlowCompareItem(id: tab.id, title: title.flatMap { $0.isEmpty ? nil : $0 } ?? url.host ?? url.absoluteString, url: url)
        }
        guard pages.count >= 2 else {
            showFlowAlert("Open two web pages to compare", detail: "Compare View works with website tabs that are already open in Vaeltrio.")
            return
        }
        flowCompareController.show(pages: pages, primaryID: selectedTabID)
    }

    private func promptFlowName(title: String, current: String) -> String? {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = "Choose a short name for your browser workspace."
        let field = NSTextField(string: current)
        field.frame = NSRect(x: 0, y: 0, width: 280, height: 25)
        alert.accessoryView = field
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        guard alert.runModal() == .alertFirstButtonReturn else { return nil }
        let name = String(field.stringValue.trimmingCharacters(in: .whitespacesAndNewlines).prefix(32))
        return name.isEmpty ? nil : name
    }

    private func showFlowAlert(_ message: String, detail: String) {
        let alert = NSAlert()
        alert.messageText = message
        alert.informativeText = detail
        alert.runModal()
    }

    // MARK: - Pinned, reorderable tabs

    private func clearSingletonGroups() {
        let counts = Dictionary(grouping:tabs.compactMap(\.group), by: { $0 })
        for tab in tabs {
            if let group = tab.group, counts[group]?.count == 1 {
                tab.group = nil
                sizeTab(tab)
            }
        }
    }

    private func animateTabChange() {
        guard window.isVisible, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        tabBar.wantsLayer = true
        let fade = CATransition()
        fade.type = .fade
        fade.duration = 0.12
        fade.timingFunction = CAMediaTimingFunction(name:.easeOut)
        tabBar.layer?.add(fade,forKey:"tabChange")
    }

    private func refreshTabStripOrder() {
        clearSingletonGroups()
        for tab in tabs {
            tabBar.removeArrangedSubview(tab.itemView)
            tab.itemView.removeFromSuperview()
        }
        for (index, tab) in tabs.enumerated() {
            tabBar.insertArrangedSubview(tab.itemView, at: index)
            updateTab(tab, refreshStyles: false)
        }
        updateTabStyles()
        scheduleSessionSave()
    }

    @discardableResult
    private func moveTab(from movingID: UUID, to targetID: UUID) -> Bool {
        let snapshots = tabs.map { FlowTabState(id: $0.id, pinned: $0.isPinned) }
        let moved = FlowOrder.moved(snapshots, from: movingID, to: targetID)
        guard moved.map(\.id) != snapshots.map(\.id) else { return false }
        let byID = Dictionary(uniqueKeysWithValues: tabs.map { ($0.id, $0) })
        tabs = moved.compactMap { byID[$0.id] }
        refreshTabStripOrder()
        return true
    }

    @objc private func togglePinFromMenu(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String,
              let tab = tab(id: raw) else { return }
        tab.isPinned.toggle()
        tab.group = nil
        tabs = tabs.filter(\.isPinned) + tabs.filter { !$0.isPinned }
        refreshTabStripOrder()
    }

    @objc private func moveTabLeft(_ sender: NSMenuItem) {
        guard let tab = tab(id: sender.representedObject as? String),
              let idx = tabs.firstIndex(where: { $0.id == tab.id }), idx > 0 else { return }
        _ = moveTab(from: tab.id, to: tabs[idx - 1].id)
    }

    @objc private func moveTabRight(_ sender: NSMenuItem) {
        guard let tab = tab(id: sender.representedObject as? String),
              let idx = tabs.firstIndex(where: { $0.id == tab.id }), idx + 1 < tabs.count else { return }
        _ = moveTab(from: tab.id, to: tabs[idx + 1].id)
    }

    @objc private func closeFromMenu(_ item: NSMenuItem) {
        closeTab(id: item.representedObject as? String)
    }

    private func tabContextMenu(id: UUID) -> NSMenu {
        let menu = NSMenu(title: "Tab")
        for (title, action) in [
            ("Pin Tab", #selector(togglePinFromMenu(_:))),
            ("Snooze Tab…", #selector(snoozeFromMenu(_:))),
            ("Add to Research Canvas", #selector(addResearchTab(_:))),
            ("Open in Split View", #selector(splitWithTab(_:))),
            ("Move Left", #selector(moveTabLeft(_:))),
            ("Move Right", #selector(moveTabRight(_:))),
            ("Close Tab", #selector(closeFromMenu(_:)))
        ] {
            let entry = NSMenuItem(title: title, action: action, keyEquivalent: "")
            entry.representedObject = id.uuidString
            entry.target = self
            menu.addItem(entry)
        }
        return menu
    }

    @objc private func toggleCurrentTabPin() {
        guard let tab = selectedTab else { return }
        tab.isPinned.toggle()
        tab.group = nil
        tabs = tabs.filter(\.isPinned) + tabs.filter { !$0.isPinned }
        refreshTabStripOrder()
    }

    // MARK: - Gallery and local Focus Reader

    @objc private func showMorph() {
        guard let tab = selectedTab, !tab.isInternalPage, !tab.webView.isLoading,
              let url = tab.webView.url, MorphEffect.origin(url) != nil else {
            showFlowAlert("Morph unavailable", detail: "Open a loaded website to transform its appearance.")
            return
        }
        MorphController.show(for: tab.webView)
    }

    @objc private func showDimension() {
        let links: [DimensionController.Link] = tabs.compactMap { tab in
            guard tab.sessionEntry.kind == .website, let raw = tab.sessionEntry.value,
                  let url = URL(string: raw), MorphEffect.origin(url) != nil else { return nil }
            return DimensionController.Link(title: tab.loadedView?.title ?? url.host ?? "Website", url: url)
        }
        let activeID = flowState.activeSpaceID
        dimension.show(space: activeID, name: flowState.activeSpace?.name ?? "My Space",
                       validSpaces: Set(flowState.spaces.map(\.id)), links: links) { [weak self] url in
            guard let self, self.flowState.activeSpaceID == activeID else { return }
            if let existing = self.tabs.first(where: { $0.sessionEntry.value == url.absoluteString }) {
                self.selectTab(existing)
            } else {
                guard self.tabs.count < 40 else {
                    self.showFlowAlert("Space tab limit", detail: "Close a tab before opening another website.")
                    return
                }
                _ = self.createTab(entry: SessionEntry(kind: .website, value: url.absoluteString))
            }
            self.window.makeKeyAndOrderFront(nil)
        }
    }

    @objc private func showFlowGallery() {
        let items = tabs.map { tab in
            FlowGalleryItem(
                id: tab.id,
                title: tab.loadedView?.title ?? tab.button.title,
                detail: tab.loadedView?.url?.absoluteString ?? tab.sessionEntry.value ?? "New Tab",
                pinned: tab.isPinned,
                webView: tab.loadedView,
                isLoaded: tab.hasLoaded
            )
        }
        flowGallery.show(items: items) { [weak self] id in
            guard let self, let tab = self.tabs.first(where: { $0.id == id }) else { return }
            self.selectTab(tab)
            self.window.makeKeyAndOrderFront(nil)
        }
    }

    @objc private func showFocusReader() {
        guard let tab = selectedTab, !tab.isInternalPage,
              let pageURL = tab.webView.url,
              ["http", "https"].contains(pageURL.scheme?.lowercased() ?? "") else {
            showFlowAlert("Reader unavailable", detail: "Open an article on a website to use Focus Reader.")
            return
        }
        // Extract only visible article-like text. Never execute scripts in the reader,
        // save body content, or replace the original WKWebView navigation state.
        let extract = #"""
        (() => {
          const root = document.querySelector('article, [role="main"], main') || document.body;
          if (!root) return null;
          const nodes = Array.from(root.querySelectorAll('h1,h2,h3,p,blockquote,li'));
          const chunks = nodes.map(el => (el.innerText || '').trim())
            .filter(v => v.length > 30 && v.length < 15000);
          const text = (chunks.length >= 3 ? chunks.join('\n\n') : root.innerText || '')
            .trim().slice(0, 100000);
          return {title: document.title || 'Untitled article', text};
        })();
        """#
        tab.webView.evaluateJavaScript(extract) { [weak self, weak tab] value, _ in
            guard let self, let tab,
                  self.tabs.contains(where: { $0 === tab }),
                  tab.loadedView?.url == pageURL,
                  let response = value as? [String: Any],
                  let text = response["text"] as? String,
                  text.trimmingCharacters(in: .whitespacesAndNewlines).count >= 100 else {
                self?.showFlowAlert("Nothing readable found", detail: "This page does not contain enough article text to open Focus Reader.")
                return
            }
            let title = response["title"] as? String ?? "Article"
            self.flowReader.show(title: title, body: text, source: pageURL)
        }
    }

    // MARK: - Orbit: keyboard-first commands, tab recovery, and page search

    @objc private func showOrbitPalette() { presentPalette(recall: false) }
    @objc private func showRecall() { presentPalette(recall: true) }

    private func presentPalette(recall: Bool) {
        if addressPopover?.isShown == true { addressPopover.performClose(nil) }
        if orbitPalette == nil {
            orbitPalette = OrbitCommandPaletteController(
                window: window, anchor: addressField,
                items: { [weak self] input in self?.orbitItems(matching: input) ?? [] }
            )
        }
        orbitPalette?.show(recall: recall)
    }

    private func orbitItems(matching input: String) -> [OrbitCommandPaletteController.Item] {
        let query = input.trimmingCharacters(in: .whitespacesAndNewlines)
        let isRecall = Recall.recognizes(query)
        let term = query.lowercased().hasPrefix("recall ") ? String(query.dropFirst(7)) : query
        let researchItems = term.isEmpty ? [] : researchResults(term)
        if isRecall {
            let filter = Recall(query)
            let matches: [(HistoryEntry, Int)] = history.compactMap { entry in
                guard let value = entry.sessionEntry.value,
                      let score = filter.score(title: entry.title, value: value,
                                               search: entry.sessionEntry.kind == .search, date: entry.visitedAt)
                else { return nil }
                return (entry, score)
            }
            let historyItems: [OrbitCommandPaletteController.Item] = matches.sorted { $0.1 == $1.1 ? $0.0.visitedAt > $1.0.visitedAt : $0.1 > $1.1 }
                .prefix(7).map { entry, _ in
                    let snapshot = entry.sessionEntry
                    let when = entry.visitedAt.formatted(date: .abbreviated, time: .shortened)
                    let site = snapshot.kind == .search ? "Search" : URL(string: snapshot.value ?? "")?.host ?? "Page"
                    let id = entry.id
                    return .init(title: String(entry.title.prefix(45)), detail: when + " · " + site,
                                 symbol: "clock.arrow.circlepath") { [weak self] in
                        guard let self, self.history.contains(where: { $0.id == id }) else { return }
                        if let tab = self.tabs.first(where: {
                            $0.sessionEntry.kind == snapshot.kind && $0.sessionEntry.value == snapshot.value
                        }) { self.selectTab(tab) }
                        else if self.tabs.count < 40 { _ = self.createTab(entry: snapshot) }
                        else { self.showFlowAlert("Space tab limit", detail: "Close a tab to open another page.") }
                    }
                }
            return Array((researchItems + historyItems).prefix(7))
        }
        var scored: [(score: Int, item: OrbitCommandPaletteController.Item)] = researchItems.enumerated().map { (500 - $0.offset, $0.element) }
        func offer(_ title: String, _ detail: String, _ symbol: String,
                   bonus: Int = 0, _ perform: @escaping () -> Void) {
            let score = FlowOmniRank.score(title: title, detail: detail, query: query)
            guard query.isEmpty || score > 0 else { return }
            scored.append((score + bonus, .init(title: title, detail: detail, symbol: symbol, perform: perform)))
        }
        if !query.isEmpty, let destination = NovaNavigation.resolve(query) {
            switch destination {
            case .website(let url):
                offer("Open \(url.host ?? query)", url.absoluteString, "globe", bonus: 5) { [weak self] in
                    guard let self, let tab = self.selectedTab else { return }
                    self.navigate(url.absoluteString, in: tab)
                }
            case .search:
                offer("Search Vaeltrio for “\(query)”", "Web search", "magnifyingglass", bonus: 5) { [weak self] in
                    guard let self, let tab = self.selectedTab else { return }
                    self.loadSearch(query, in: tab)
                }
            }
        }
        if let tab = selectedTab, tab.sessionEntry.kind != .home {
            offer("Snooze Tab", "Bring this page back later in the same Space", "moon.zzz", bonus: 33) { [weak self] in self?.snoozeCurrentTab() }
        }
        if currentBookmarkURL != nil {
            offer("Send to Phone", "Scan a QR code to open this link on a phone", "qrcode", bonus: 36) { [weak self] in self?.sendToPhone() }
        }
        if let queue = flowState.activeSpace?.snoozed, !queue.isEmpty {
            offer("Snoozed Tabs", "Wake or reschedule tabs in this Space", "clock", bonus: 35) { [weak self] in self?.showSnoozedTabs() }
        }
        offer("Space Time Machine", "Preview a checkpoint and recover tabs in a new Space", "clock.arrow.circlepath", bonus: 38) { [weak self] in self?.showTimeMachine() }
        if continuityEnabled {
            offer("Save Checkpoint", "Remember tabs, groups and Split View", "clock.badge.checkmark", bonus: 28) { [weak self] in self?.saveCheckpoint() }
            if let mark = continuity.latest {
                offer(mark.detail, mark.title, "bookmark", bonus: 36) { [weak self] in self?.resumeReading(mark) }
            }
        }
        offer("Customize Space", "Wallpaper, accent, layout and shortcuts", "paintpalette", bonus: 45) { [weak self] in self?.customizeSpace() }
        if shortcutURL != nil {
            offer(shortcutAction, "New tab shortcuts in this Space", "pin", bonus: 30) { [weak self] in self?.toggleShortcut() }
        }
        offer("Research Sidebar", "Search highlights, notes and sources · ⇧⌘E", "sidebar.right", bonus:38) { [weak self] in self?.toggleResearch() }
        offer("Save Highlight", "Keep selected text in this Space", "highlighter") { [weak self] in self?.saveHighlight() }
        offer("Cite This Page", "APA, MLA or Harvard citation", "quote.opening") { [weak self] in self?.citePage() }
        offer("Tab Cleanup", "Review duplicate and inactive tabs", "square.stack.3d.up") { [weak self] in self?.cleanTabs() }
        offer("Research Canvas", "Collect sources, notes and citations · ⇧⌘Y", "books.vertical", bonus: 34) { [weak self] in self?.showCanvas() }
        offer("Smart Tab Groups", "Organize related tabs · ⇧⌘U", "rectangle.3.group") { [weak self] in self?.smartGroups() }
        offer(focusMode ? "Exit Focus Mode" : "Focus Mode", "Toggle browser controls · ⇧⌘F", "scope") { [weak self] in self?.toggleFocusMode() }
        if desktopBridge.companion != nil {
            if split.isOpen {
                offer("Compare both tabs in Caelvyr", "Review excerpts from both panes", "rectangle.split.2x1", bonus: 40) { [weak self] in
                    self?.desktopBridge.compare { [weak self] in
                        guard let self, let active = self.selectedTabID, let other = self.split.other(active) else { return nil }
                        return self.tabs.first { $0.id == other }?.loadedView
                    }
                }
            }
            for action in [DesktopAction.ask, .study, .patch] {
                offer(action.label, action.detail.0, action.detail.1, bonus: 36) { [weak self] in
                    self?.desktopBridge.capture(action)
                }
            }
        }
        for item in essentialsCommands {
            offer(item.title, item.detail, item.symbol) { [weak self] in
                guard let self else { return }
                NSApp.sendAction(item.action, to: self, from: nil)
            }
        }
        offer("Ad and tracker blocking", "Privacy · Block ads and trackers or allow this site", "shield") { [weak self] in self?.showProtection() }
        offer(split.isOpen ? "Exit Split View" : "Split View", "Live tabs side by side", "rectangle.split.2x1", bonus: 40) { [weak self] in self?.toggleLiveSplit() }
        offer("Performance", "Browser memory, sleeping tabs, preloading and adaptive themes", "speedometer", bonus: 40) { [weak self] in self?.showPerformance() }
        offer("Cycle tab layout", "Vertical tabs, compact sidebar or horizontal tabs", "sidebar.left", bonus: 40) { [weak self] in self?.cycleLayout() }
        offer("Sleep background tabs", "Release eligible inactive pages", "moon.zzz") { [weak self] in self?.sleepBackground() }
        if !query.isEmpty {
            for deck in intelligence.library.decks {
                offer(deck.title, "Study deck · " + String(deck.note.prefix(200)), "book", bonus: 20) { [weak self] in
                    self?.intelligence.selectedDeck = deck.id
                    self?.showStudy()
                }
            }
            for watch in intelligence.library.watches {
                offer(watch.title, "Watchlist · " + watch.latest, "bell") { [weak self] in self?.openBranch(watch.url, parent: nil) }
            }
            for trail in savedTrails {
                offer(trail.name, "Restore Trail · " + String(trail.tabs.count) + " tabs", "bookmark") { [weak self] in self?.addTrailToCurrentSpace(trail.id) }
            }
        }
        offer("New Tab", "Open a fresh tab", "plus") { [weak self] in self?.newTab() }
        offer("Vaeltrio Morph", "Transform website appearance with reversible local styles", "wand.and.stars") { [weak self] in self?.showMorph() }
        offer("Vaeltrio Dimension", "Spatial canvas for websites and notes", "rectangle.3.group") { [weak self] in self?.showDimension() }
        offer("Memory Map", "Find a page by color, day or title", "brain") { [weak self] in self?.showMemory() }
        offer("Study Mode", "Make cards and take notes", "book") { [weak self] in self?.showStudy() }
        offer("Watchlist", "Track text changes on public pages", "bell") { [weak self] in self?.showWatches() }
        offer("Rabbit Holes", "Explore this Space’s browsing tree", "arrow.triangle.branch") { [weak self] in self?.showTree() }
        offer("Visual Tab Gallery", "Browse open tab snapshots", "square.grid.2x2") { [weak self] in self?.showFlowGallery() }
        offer("Save Current Space as Trail", "Keep this set of tabs for later", "bookmark") { [weak self] in self?.saveCurrentSpaceAsTrail() }
        offer("Open Vaeltrio Trails", "Browse and restore saved research", "point.topleft.down.to.point.bottomright.curvepath") { [weak self] in self?.showSavedTrails() }
        let comparablePageCount = tabs.filter { tab in
            guard !tab.isInternalPage, let url = tab.pageURL else { return false }
            return ["http", "https"].contains(url.scheme?.lowercased() ?? "")
        }.count
        if comparablePageCount >= 2 {
            offer("Compare Open Pages", "View two website tabs side by side", "rectangle.split.2x1") { [weak self] in self?.showComparePages() }
        }
        offer("Focus Reader", "Read the current article without distractions", "text.book.closed") { [weak self] in self?.showFocusReader() }
        offer("Find in Page", "Search text on the current page", "text.magnifyingglass") { [weak self] in self?.showFindOnPage() }
        offer("Downloads", "Show recent downloads", "arrow.down.circle") { [weak self] in
            guard let self else { return }
            self.showDownloadsMenu(self.downloadsButton)
        }
        offer("Address Bar", "Enter a URL or search", "globe") { [weak self] in self?.focusAddress() }
        if !recentlyClosedTabs.isEmpty {
            offer("Tab Rewind — Reopen Closed Tab", "Restore last closed page", "arrow.uturn.backward") { [weak self] in self?.reopenClosedTab() }
        }
        for space in flowState.spaces where space.id != flowState.activeSpaceID {
            offer("Switch to \(space.name)", "Browser workspace", "rectangle.3.group") { [weak self] in self?.switchToSpace(space.id) }
        }
        for tab in tabs {
            let id = tab.id
            let title = tab.loadedView?.title ?? tab.button.title
            offer(title, tab.sessionEntry.value ?? "Open tab", tab.isPinned ? "pin.fill" : "square.on.square", bonus: 30) { [weak self] in
                guard let self, let tab = self.tabs.first(where: { $0.id == id }) else { return }
                self.selectTab(tab)
            }
        }
        for bookmark in bookmarks.reversed() {
            let entry = SessionEntry(kind: .website, value: bookmark.url)
            offer(bookmark.title, bookmark.url, "star") { [weak self] in
                guard let self, let tab = self.selectedTab else { return }
                self.openSessionEntry(entry, in: tab)
            }
        }
        for entry in history.prefix(100) {
            let snapshot = entry.sessionEntry
            offer(entry.title, snapshot.value ?? "Recent", "clock") { [weak self] in
                guard let self, let tab = self.selectedTab else { return }
                self.openSessionEntry(snapshot, in: tab)
            }
        }
        return scored.enumerated()
            .sorted { left, right in
                left.element.score == right.element.score ? left.offset < right.offset
                    : left.element.score > right.element.score
            }
            .map(\.element.item)
    }

    @objc private func showFindOnPage() {
        guard let page = selectedTab?.webView else { return }
        if orbitFinder == nil { orbitFinder = OrbitFindController(window: window, anchor: addressField) }
        orbitFinder?.show(for: page)
    }

    private func openBranch(_ url: URL, parent: UUID?) {
        guard tabs.count < 40 else {
            showFlowAlert("Space tab limit", detail: "Close a tab to open another page.")
            return
        }
        let child = createTab(entry: SessionEntry(kind: .website, value: url.absoluteString), select: false, loadImmediately: false)
        child.visitID = parent
        selectTab(child)
    }

    @objc private func showIntelligence() {
        intelligence.show(intelligence.library.watches.contains(where: { $0.changed }) ? .watches : .memory)
    }
    @objc private func showMemory() { intelligence.show(.memory) }
    @objc private func showStudy() { intelligence.show(.study) }
    @objc private func showWatches() { intelligence.show(.watches) }

    private func syncVisits() {
        intelligence.visits = history.compactMap { entry in
            guard entry.sessionEntry.kind == .website, let raw = entry.sessionEntry.value,
                  let url = URL(string: raw) else { return nil }
            return MemoryVisit(id: entry.id, title: entry.title, url: url, date: entry.visitedAt, color: entry.color)
        }
    }

    private func rememberColor(_ view: WKWebView, url: URL) {
        guard let visit = history.first, visit.sessionEntry.value == url.absoluteString else { return }
        let script = #"""
        (() => {
          const counts = {};
          for (const e of [document.body,document.documentElement,...Array.from(document.querySelectorAll('header,nav,h1,button')).slice(0,12),...Array.from(document.links).slice(0,16)]) {
            if (!e || !e.getClientRects().length) continue;
            const style = getComputedStyle(e);
            for (const rgb of [style.backgroundColor,style.color]) {
              const parts = rgb.match(/[0-9.]+/g)?.map(Number);
              if (!rgb.startsWith('rgb') || !parts || parts[3] === 0) continue;
              const [r,g,b] = parts, m = Math.max(r,g,b), d = m - Math.min(r,g,b);
              if (d < 36 || m < 65) continue;
              const hue = (360 + 60 * (m === r ? (g-b)/d : m === g ? 2+(b-r)/d : 4+(r-g)/d)) % 360;
              const name = hue<16 || hue>=345 ? 'red' : hue<42 ? 'orange' : hue<70 ? 'yellow' : hue<175 ? 'green' : hue<252 ? 'blue' : hue<305 ? 'purple' : 'pink';
              counts[name] = (counts[name] || 0) + (rgb === style.backgroundColor ? 4 : 1);
            }
          }
          return Object.keys(counts).sort((a,b)=>counts[b]-counts[a])[0] || 'gray';
        })()
        """#
        view.evaluateJavaScript(script, in: nil, in: .defaultClient) { [weak self, weak view] result in
            guard let self, view?.url == url, case .success(let value) = result,
                  let color = value as? String, let i = self.history.firstIndex(where: { $0.id == visit.id }) else { return }
            if let view, let tab = self.tab(for: view), view.themeColor == nil {
                let colors: [String: NSColor] = ["red": .systemRed, "orange": .systemOrange, "yellow": .systemYellow,
                    "green": .systemGreen, "blue": .systemBlue, "purple": .systemPurple, "pink": .systemPink]
                tab.lastAccent = colors[color]
                if tab.id == self.selectedTabID { self.updateTabStyles() }
            }
            self.history[i].color = color
            self.saveHistory()
        }
    }

    @objc private func showTree() {
        let menu = NSMenu()
        let rows = trees[flowState.activeSpaceID]?.rows() ?? []
        menu.addItem(withTitle: rows.isEmpty ? "Visit a website to start a Rabbit Hole" : "Rabbit Holes  ·  " + (flowState.activeSpace?.name ?? "This Space"), action: nil, keyEquivalent: "")
        for (visit, depth) in rows {
            let item = NSMenuItem(title: (depth == 0 ? "" : "↳  ") + visit.title, action: #selector(openVisit(_:)), keyEquivalent: "")
            item.indentationLevel = min(depth, 10)
            item.toolTip = visit.url.absoluteString
            item.representedObject = visit
            item.target = self
            if selectedTab?.visitID == visit.id { item.state = .on }
            menu.addItem(item)
        }
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: treeButton.bounds.minY), in: treeButton)
    }

    @objc private func openVisit(_ sender: NSMenuItem) {
        guard let visit = sender.representedObject as? DiscoveryTree.Visit else { return }
        if let existing = tabs.first(where: { $0.visitID == visit.id && $0.pageURL == visit.url }) {
            selectTab(existing)
        } else {
            openBranch(visit.url, parent: visit.id)
        }
    }

    @objc private func reopenClosedTab() {
        guard !recentlyClosedTabs.isEmpty else { return }
        guard tabs.count < 40 else {
            showFlowAlert("Space tab limit", detail: "Close a tab before reopening another in this Space.")
            return
        }
        let closed = recentlyClosedTabs.removeFirst()
        let tab = createTab(entry: closed.entry, select: false, loadImmediately: false, pinned: closed.pinned)
        tab.visitID = closed.visitID
        if let state = closed.state {
            attachWebView(to: tab)
            tab.webView.interactionState = state
            tab.hasLoaded = tab.webView.backForwardList.currentItem != nil
        }
        selectTab(tab)
    }

    @objc private func selectTabByNumber(_ item: NSMenuItem) {
        guard tabs.indices.contains(item.tag) else { return }
        selectTab(tabs[item.tag])
    }

    private func makeSymbolButton(_ symbol: String, tooltip: String, action: Selector) -> NSButton {
        let image = NSImage(systemSymbolName: symbol, accessibilityDescription: tooltip)
        let button = NSButton(image: image ?? NSImage(), target: self, action: action)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.bezelStyle = .toolbar
        button.isBordered = false
        button.contentTintColor = .secondaryLabelColor
        button.toolTip = tooltip
        button.setContentHuggingPriority(.required, for: .horizontal)
        button.widthAnchor.constraint(equalToConstant: 30).isActive = true
        button.heightAnchor.constraint(equalToConstant: 30).isActive = true
        return button
    }

    private func attachWebView(to tab: BrowserTab, configuration supplied: WKWebViewConfiguration? = nil) {
        guard tab.loadedView == nil else { return }
        let configuration = supplied ?? WKWebViewConfiguration()
        configuration.userContentController = WKUserContentController()
        configuration.userContentController.addUserScript(Velocity.editTracker)
        ReadingTracker.install(in: configuration.userContentController, handler: self)
        configuration.userContentController.add(self, name: "novaNavigate")
        configuration.userContentController.add(self, name: "spaceHome")
        configuration.userContentController.add(self, name: "novaCache")
        ContentBlocker.shared.install(in: configuration)
        configuration.userContentController.add(self, contentWorld:.defaultClient, name:InsightWeb.channel)
        configuration.userContentController.addUserScript(InsightWeb.tracker)
        let webView = InsightWebView(frame: .zero, configuration: configuration)
        webView.performAction = { [weak self, weak webView] action in
            guard let self, let webView, let tab = self.tab(for:webView) else { return }
            if self.selectedTab !== tab && self.split.contains(tab.id) { self.selectTab(tab) }
            guard self.selectedTab === tab else { return }
            switch action {
            case .highlight: self.saveHighlight()
            case .explain: self.explainSelection()
            case .cite: self.citePage()
            case .copy:
                let url = webView.url
                webView.evaluateJavaScript("getSelection().toString()",in:nil,in:.defaultClient) { [weak self,weak webView] result in
                    guard let webView, self?.selectedTab?.loadedView === webView, webView.url == url,
                          case .success(let text) = result, let text = text as? String, !text.isEmpty else { return }
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(text,forType:.string)
                }
            }
        }
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.allowsBackForwardNavigationGestures = true

        tab.loadedView = webView
        tab.progressObservation = webView.observe(\.estimatedProgress, options: [.new]) { [weak self] webView, _ in
            DispatchQueue.main.async { self?.updateProgress(for: webView) }
        }
        tab.titleObservation = webView.observe(\.title, options: [.new]) { [weak self, weak tab] _, _ in
            DispatchQueue.main.async {
                guard let self, let tab, self.tabs.contains(where:{ $0 === tab }), tab.loadedView != nil else { return }
                self.updateTab(tab,refreshStyles:false)
            }
        }
    }

    private func createTab(
        entry: SessionEntry = SessionEntry(kind: .home, value: nil),
        select: Bool = true,
        loadImmediately: Bool = true,
        id: UUID = UUID(),
        pinned: Bool = false
    ) -> BrowserTab {
        let tabButton = FlowDraggableTabButton(title: "New Tab", target: self, action: #selector(selectTabFromButton(_:)))
        tabButton.menu = tabContextMenu(id: id)
        tabButton.identifier = NSUserInterfaceItemIdentifier(id.uuidString)
        tabButton.bezelStyle = .toolbar
        tabButton.image = NSImage(systemSymbolName: "globe", accessibilityDescription: "Vaeltrio tab")
        tabButton.imagePosition = .imageLeading
        tabButton.alignment = .left
        tabButton.lineBreakMode = .byTruncatingTail
        tabButton.setContentHuggingPriority(.defaultLow, for: .horizontal)
        tabButton.translatesAutoresizingMaskIntoConstraints = false
        tabButton.widthAnchor.constraint(equalToConstant: 178).isActive = true

        let closeButton = NSButton(title: "×", target: self, action: #selector(closeTabFromButton(_:)))
        closeButton.identifier = NSUserInterfaceItemIdentifier(id.uuidString)
        closeButton.bezelStyle = .inline
        closeButton.font = NSFont.systemFont(ofSize: 16)
        closeButton.setContentHuggingPriority(.required, for: .horizontal)
        closeButton.translatesAutoresizingMaskIntoConstraints = false
        closeButton.widthAnchor.constraint(equalToConstant: 24).isActive = true

        let itemView = FrostTabStackView(views: [tabButton, closeButton])
        itemView.orientation = .horizontal
        itemView.alignment = .centerY
        itemView.distribution = .fill
        itemView.spacing = 2
        itemView.translatesAutoresizingMaskIntoConstraints = false
        itemView.widthAnchor.constraint(equalToConstant: 208).isActive = true
        tabButton.heightAnchor.constraint(equalToConstant: 36).isActive = true
        itemView.heightAnchor.constraint(equalToConstant: 40).isActive = true

        let tab = BrowserTab(id: id, button: tabButton, closeButton: closeButton, itemView: itemView, sessionEntry: entry)
        tab.isPinned = pinned
        itemView.hover = { [weak self, weak tab] in
            guard let self, let tab, UserDefaults.standard.bool(forKey: Velocity.preloadKey),
                  self.tabs.contains(where: { $0 === tab }), !tab.hasLoaded, !tab.isSleeping,
                  tab.sessionEntry.kind == .website, tab.pageURL?.scheme == "https",
                  Date().timeIntervalSince(self.lastPreload) > 3,
                  !ProcessInfo.processInfo.isLowPowerModeEnabled,
                  !self.tabs.contains(where: { $0.loadedView?.isLoading == true }) else { return }
            self.lastPreload = Date()
            tab.idleSince = Date()
            self.loadTabIfNeeded(tab)
        }
        sizeTab(tab)
        itemView.registerForDraggedTypes([FlowDraggableTabButton.tabPasteboardType])
        itemView.wantsLayer = true
        itemView.onTabDrop = { [weak self] movingID, targetID in
            self?.moveTab(from: movingID, to: targetID) ?? false
        }
        tab.isInternalPage = entry.kind != .website
        itemView.identifier = NSUserInterfaceItemIdentifier(id.uuidString)
        if pinned {
            let insertion = tabs.firstIndex(where: { !$0.isPinned }) ?? tabs.count
            tabs.insert(tab, at: insertion)
        } else {
            tabs.append(tab)
        }
        tabBar.insertArrangedSubview(itemView, at: tabs.firstIndex(where: { $0.id == id }) ?? 0)

        if select { animateTabChange(); selectTab(tab) }
        else if loadImmediately { loadTabIfNeeded(tab) }
        scheduleSessionSave()
        return tab
    }

    @objc private func toggleLiveSplit() {
        guard let current = selectedTab else { return }
        if split.isOpen {
            split.close()
            selectTab(current)
            return
        }
        guard let index = tabs.firstIndex(where: { $0 === current }) else { return }
        let other = tabs.count == 1 ? createTab(select: false, loadImmediately: false) :
            tabs[index + 1 < tabs.count ? index + 1 : index - 1]
        beginSplit(current, other)
    }

    @objc private func splitWithTab(_ sender: NSMenuItem) {
        guard let current = selectedTab, let other = tab(id: sender.representedObject as? String) else { return }
        if other === current { toggleLiveSplit() }
        else { beginSplit(current, other) }
    }

    private func beginSplit(_ current: BrowserTab, _ other: BrowserTab, restoring: FlowSplit? = nil) {
        ghost.dismiss()
        loadTabIfNeeded(current)
        loadTabIfNeeded(other)
        split.show(in: contentHost, left: (current.id, current.webView), right: (other.id, other.webView), fraction: restoring?.fraction ?? 0.5) { [weak self] id in
            guard let self, let tab = self.tabs.first(where: { $0.id == id }) else { return }
            self.selectTab(tab)
        }
        scheduleSessionSave()
        if restoring == nil && other.sessionEntry.kind == .home {
            selectTab(other)
            window.makeFirstResponder(addressField)
        }
    }

    private func selectTab(_ tab: BrowserTab) {
        if addressPopover?.isShown == true { addressPopover.performClose(nil) }
        ghost.dismiss()
        (selectedTab?.loadedView as? InsightWebView)?.hideTools()
        selectedTab?.idleSince = Date()
        selectedTabID = tab.id
        if tab.sessionEntry.kind == .home && tab.hasLoaded && tab.homeReading != currentReading {
            tab.dashboardStale = true
        }
        reveal(tab)
        loadTabIfNeeded(tab)
        if split.contains(tab.id) {
            split.highlight(tab.id)
        } else if tab.webView.superview !== contentHost {
            split.close()
            contentHost.subviews.forEach { $0.removeFromSuperview() }
            tab.webView.translatesAutoresizingMaskIntoConstraints = false
            contentHost.addSubview(tab.webView)
            NSLayoutConstraint.activate([
                tab.webView.leadingAnchor.constraint(equalTo: contentHost.leadingAnchor),
                tab.webView.trailingAnchor.constraint(equalTo: contentHost.trailingAnchor),
                tab.webView.topAnchor.constraint(equalTo: contentHost.topAnchor),
                tab.webView.bottomAnchor.constraint(equalTo: contentHost.bottomAnchor)
            ])
        }
        addressField.stringValue = displayAddress(for: tab.webView)
        progressIndicator.doubleValue = tab.webView.estimatedProgress
        progressIndicator.isHidden = !tab.webView.isLoading
        updateTab(tab)
        scheduleSessionSave()
    }

    private func loadTabIfNeeded(_ tab: BrowserTab) {
        guard !tab.hasLoaded else {
            if tab.dashboardStale && tab.isInternalPage && tab.sessionEntry.kind == .home { refreshDashboard(tab) }
            return
        }
        attachWebView(to: tab)
        tab.hasLoaded = true
        if let state = tab.sleepState {
            tab.sleepState = nil
            tab.webView.interactionState = state
            if tab.webView.backForwardList.currentItem != nil { return }
        }
        switch tab.sessionEntry.kind {
        case .home:
            tab.isInternalPage = true
            loadDashboard(tab)
        case .search:
            let query = tab.sessionEntry.value ?? ""
            tab.isInternalPage = true
            tab.webView.loadHTMLString(NovaOS.searchHTML(query: query, cached: cachedResults(for: query)), baseURL: nil)
        case .website:
            guard let rawURL = tab.sessionEntry.value, let url = URL(string: rawURL),
                  ["https", "http"].contains(url.scheme?.lowercased() ?? "") else {
                tab.sessionEntry = SessionEntry(kind: .home, value: nil)
                tab.isInternalPage = true
                loadDashboard(tab)
                return
            }
            tab.isInternalPage = false
            tab.webView.load(URLRequest(url: url))
        }
    }

    private var selectedTab: BrowserTab? {
        tabs.first { $0.id == selectedTabID }
    }

    private func tab(for webView: WKWebView) -> BrowserTab? {
        tabs.first { $0.loadedView === webView }
    }

    private func tab(id: String?) -> BrowserTab? {
        guard let id, let uuid = UUID(uuidString: id) else { return nil }
        return tabs.first { $0.id == uuid }
    }

    private func updateTab(_ tab: BrowserTab, refreshStyles: Bool = true) {
        let pageTitle = tab.loadedView?.title?.trimmingCharacters(in: .whitespacesAndNewlines)
        let host = tab.pageURL?.host
        let title = (pageTitle?.isEmpty == false ? pageTitle : nil) ?? tab.sleepingTitle ?? host ?? (tab.loadedView == nil ? tab.button.title : "New Tab")
        let tabTitle = title == "New Tab — Vaeltrio" ? "New Tab" : title
        tab.button.title = tab.isPinned ? "📌" : (tabTitle.count > 28 ? String(tabTitle.prefix(27)) + "…" : tabTitle)
        tab.button.menu?.items.first?.title = tab.isPinned ? "Unpin Tab" : "Pin Tab"
        sizeTab(tab)
        tab.button.toolTip = [title, tab.descriptionPreview, tab.pageURL?.host].compactMap { $0 }.joined(separator: "\n")
        if tab.id == selectedTabID {
            window.title = title == NovaOS.appName || title.hasSuffix(" — \(NovaOS.appName)") ? title : "\(title) — \(NovaOS.appName)"
            if addressField.currentEditor() == nil { addressField.stringValue = displayAddress(for: tab.webView) }
            updateNavigationButtons()
            updateBookmarkButton()
        }
        if refreshStyles { updateTabStyles() }
    }

    private func displayAddress(for webView: WKWebView) -> String {
        guard let url = webView.url, url.scheme != "about" else { return "" }
        return url.absoluteString
    }

    private func updateNavigationButtons() {
        refreshProtection()
        backButton?.isEnabled = selectedTab?.webView.canGoBack ?? false
        forwardButton?.isEnabled = selectedTab?.webView.canGoForward ?? false
        reloadButton?.image = NSImage(systemSymbolName: selectedTab?.webView.isLoading == true ? "xmark" : "arrow.clockwise", accessibilityDescription: "Reload")
    }

    private func updateTabStyles() {
        let accent = activeAccent
        addressSurface.layer?.borderColor = accent.withAlphaComponent(0.45).cgColor
        addressSurface.layer?.borderWidth = 1
        layoutButton.contentTintColor = accent
        phoneButton?.contentTintColor = accent
        if isCurrentPageBookmarked { bookmarkButton?.contentTintColor = accent }
        for tab in tabs {
            let selected = tab.id == selectedTabID
            // Ignore untouched background tabs on every title and selection change.
            let alpha: CGFloat = tab.isSleeping ? 0.65 : 1
            if !selected && !tab.itemView.isActiveTab && tab.itemView.alphaValue == alpha &&
                tab.button.contentTintColor == .secondaryLabelColor { continue }
            if selected { tab.itemView.accent = accent }
            tab.itemView.alphaValue = alpha
            tab.itemView.isActiveTab = selected
            tab.button.font = NSFont.systemFont(ofSize: 12, weight: selected ? .semibold : .medium)
            tab.button.isBordered = false
            tab.button.contentTintColor = selected ? .labelColor : .secondaryLabelColor
            tab.closeButton.contentTintColor = .tertiaryLabelColor
        }
    }

    private func updateProgress(for webView: WKWebView) {
        guard let tab = tab(for: webView), tab.id == selectedTabID else { return }
        progressIndicator.doubleValue = webView.estimatedProgress
        progressIndicator.isHidden = !webView.isLoading
    }

    private func loadSearch(_ query: String, in tab: BrowserTab) {
        let input = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !input.isEmpty else { return }
        tab.visitID = nil
        tab.sessionEntry = SessionEntry(kind: .search, value: input)
        tab.isInternalPage = true
        tab.hasLoaded = true
        tab.webView.loadHTMLString(NovaOS.searchHTML(query: input, cached: cachedResults(for: input)), baseURL: nil)
        recordHistory(for: tab.sessionEntry, title: "Search: \(input)")
        scheduleSessionSave()
    }

    private func openSessionEntry(_ entry: SessionEntry, in tab: BrowserTab) {
        switch entry.kind {
        case .home:
            tab.sessionEntry = SessionEntry(kind: .home, value: nil)
            tab.isInternalPage = true
            tab.hasLoaded = true
            loadDashboard(tab)
            scheduleSessionSave()
        case .search:
            loadSearch(entry.value ?? "", in: tab)
        case .website:
            navigate(entry.value ?? "", in: tab)
        }
    }

    private func navigate(_ text: String, in tab: BrowserTab) {
        guard let destination = NovaNavigation.resolve(text) else { return }
        switch destination {
        case .search(let input):
            loadSearch(input, in: tab)
        case .website(let url):
            tab.visitID = nil
            tab.sessionEntry = SessionEntry(kind: .website, value: url.absoluteString)
            tab.isInternalPage = false
            if tab.id == selectedTabID { addressField.stringValue = url.absoluteString }
            tab.webView.load(URLRequest(url: url))
            tab.hasLoaded = true
            scheduleSessionSave()
        }
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        if message.name == InsightWeb.channel {
            guard message.frameInfo.isMainFrame, let view = message.webView as? InsightWebView,
                  let tab = tab(for:view), !tab.isInternalPage, view.configuration.websiteDataStore.isPersistent,
                  selectedTab === tab || split.contains(tab.id), let coords = message.body as? [Double] else { return }
            view.tools(coords)
            return
        }
        if message.name == ReadingTracker.handler {
            receiveProgress(message)
            return
        }
        guard message.frameInfo.isMainFrame, let webView = message.webView,
              let tab = tab(for: webView), tab.isInternalPage else { return }
        if message.name == "spaceHome" {
            guard let payload = message.body as? [String: String], let ticket = tab.homeTicket,
                  payload["ticket"] == ticket.uuidString, let action = payload["action"],
                  message.frameInfo.request.url?.absoluteString == "about:blank" else { return }
            if action == "visible" {
                // WebKit can restore the local page from its back/forward cache.
                guard webView.url?.absoluteString == "about:blank" else { return }
                if tab.sessionEntry.kind != .home {
                    tab.sessionEntry = SessionEntry(kind: .home, value: nil)
                    tab.visitID = nil
                    scheduleSessionSave()
                }
                return
            }
            DispatchQueue.main.async { [weak self, weak tab] in
                guard let self, let tab, self.selectedTab === tab, tab.homeTicket == ticket,
                      tab.sessionEntry.kind == .home, tab.isInternalPage,
                      tab.loadedView?.url?.scheme == "about" else { return }
                switch action {
                case "canvas": self.showCanvas()
                case "recall": self.showRecall()
                case "spaces": self.spacesMenu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
                case "customize": self.customizeSpace()
                case "snoozed": self.showSnoozedTabs()
                case "resume":
                    if let mark = tab.homeReading { self.resumeReading(mark) }
                default: break
                }
            }
        } else if message.name == "novaNavigate", let input = message.body as? String {
            navigate(input, in: tab)
        } else if message.name == "novaCache", let body = message.body as? [String: Any],
                  let query = body["query"] as? String, let type = body["type"] as? String,
                  let data = body["data"] as? [String: Any] {
            rememberResults(data, query: query, type: type)
            scheduleSessionSave()
        }
    }

    private func cachedResults(for query: String) -> [String: Any] {
        let now = Date()
        recentSearches = recentSearches.filter { now.timeIntervalSince($0.value.time) < 300 }
        var entries: [String: Any] = [:]
        for (key, value) in recentSearches where key.query == query {
            entries[key.type] = ["time": value.time.timeIntervalSince1970 * 1000, "data": value.data]
        }
        return entries
    }

    private func rememberResults(_ data: [String: Any], query: String, type: String) {
        guard !query.isEmpty, query.utf8.count <= 2048,
              ["all", "images", "videos", "news"].contains(type),
              let results = data["results"] as? [Any], !results.isEmpty,
              JSONSerialization.isValidJSONObject(data),
              let bytes = try? JSONSerialization.data(withJSONObject: data), bytes.count <= 256_000 else { return }
        let now = Date()
        recentSearches = recentSearches.filter { now.timeIntervalSince($0.value.time) < 300 }
        let key = SearchKey(query: query, type: type)
        if recentSearches.count >= 40, recentSearches[key] == nil,
           let oldest = recentSearches.min(by: { $0.value.time < $1.value.time })?.key {
            recentSearches.removeValue(forKey: oldest)
        }
        recentSearches[key] = CachedSearch(data: data, time: now)
    }

    private func restoreSession() {
        if let restored = FlowStore.load(fileURL: FlowStore.applicationSupportURL) {
            flowState = restored
            if let space = flowState.activeSpace { restoreFlowTabs(space) }
            return
        }
        flowState = .fresh()
        continuity.activate(flowState.activeSpaceID)
        guard let data = UserDefaults.standard.data(forKey: Self.sessionDefaultsKey),
              let saved = try? JSONDecoder().decode(SavedSession.self, from: data), !saved.tabs.isEmpty else {
            _ = createTab()
            return
        }
        for originalEntry in saved.tabs {
            var entry = originalEntry
            switch entry.kind {
            case .home:
                entry.value = nil
                entry.cached = []
            case .search:
                guard let query = entry.value, !query.isEmpty, query.utf8.count <= 2048 else {
                    entry = SessionEntry(kind: .home, value: nil)
                    continue
                }
                entry.cached = entry.cached.filter { savedResult in
                    guard Date().timeIntervalSince(savedResult.savedAt) < 300,
                          ["all", "images", "videos", "news"].contains(savedResult.type),
                          savedResult.data.count <= 64_000,
                          let object = try? JSONSerialization.jsonObject(with: savedResult.data) as? [String: Any],
                          let results = object["results"] as? [Any], !results.isEmpty else { return false }
                    recentSearches[SearchKey(query: query, type: savedResult.type)] = CachedSearch(
                        data: object,
                        time: savedResult.savedAt
                    )
                    return true
                }
            case .website:
                if let rawURL = entry.value, let url = URL(string: rawURL),
                   ["https", "http"].contains(url.scheme?.lowercased() ?? "") {
                    entry.value = url.absoluteString
                } else {
                    entry = SessionEntry(kind: .home, value: nil)
                }
                entry.cached = []
            }
            _ = createTab(entry: entry, select: false, loadImmediately: false)
        }
        guard !tabs.isEmpty else {
            _ = createTab()
            return
        }
        let active = tabs[min(max(saved.selectedIndex, 0), tabs.count - 1)]
        selectTab(active)
    }

    private func scheduleSessionSave() {
        pendingSessionSave?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.saveSession() }
        pendingSessionSave = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45, execute: work)
    }

    private func saveSession() {
        pendingSessionSave?.cancel()
        pendingSessionSave = nil
        guard !tabs.isEmpty else { return }
        let selectedID = selectedTabID
        let selectedOriginalIndex = tabs.firstIndex { $0.id == selectedID } ?? 0
        let start = max(0, tabs.count - 25)
        var retained = Array(tabs.suffix(25))
        if selectedOriginalIndex < start {
            retained[0] = tabs[selectedOriginalIndex]
        }
        let selectedIndex = retained.firstIndex { $0.id == selectedID } ?? 0
        let entries = retained.map { tab -> SessionEntry in
            var entry = tab.sessionEntry
            entry.cached = []
            if entry.kind == .search, let query = entry.value {
                entry.cached = recentSearches.compactMap { key, value in
                    guard key.query == query,
                          Date().timeIntervalSince(value.time) < 300,
                          let bytes = try? JSONSerialization.data(withJSONObject: value.data),
                          bytes.count <= 64_000 else { return nil }
                    return SavedSearchResult(type: key.type, data: bytes, savedAt: value.time)
                }
            }
            return entry
        }
        let state = SavedSession(tabs: entries, selectedIndex: selectedIndex)
        if let data = try? JSONEncoder().encode(state) {
            UserDefaults.standard.set(data, forKey: Self.sessionDefaultsKey)
        }
        snapshotCurrentSpace()
        captureCheckpoint(.automatic)
        persistFlowState()
    }

    /// A failed save must not be silently discarded: the user could lose entire Spaces.
    private func persistFlowState() {
        if FlowStore.save(flowState, fileURL: FlowStore.applicationSupportURL) {
            hasShownSpaceSaveFailure = false
        } else if !hasShownSpaceSaveFailure {
            hasShownSpaceSaveFailure = true
            showFlowAlert("Couldn't save Spaces",
                          detail: "Vaeltrio could not save your workspace state. Check available disk space and permissions before quitting.")
        }
    }

    private func configureMenu() {
        let mainMenu = NSMenu()

        let appMenuItem = NSMenuItem()
        let appMenu = NSMenu()
        let aboutItem = NSMenuItem(title: "About Vaeltrio", action: #selector(showAbout), keyEquivalent: "")
        aboutItem.target = self
        appMenu.addItem(aboutItem)
        let updateItem = NSMenuItem(
            title: "Check for Updates…",
            action: #selector(SPUStandardUpdaterController.checkForUpdates(_:)),
            keyEquivalent: ""
        )
        updateItem.target = updaterController
        appMenu.addItem(updateItem)
        appMenu.addItem(withTitle: "Ad and Tracker Blocking…", action: #selector(showProtection), keyEquivalent: "").target = self
        let appNewTabItem = NSMenuItem(title: "New Tab", action: #selector(newTab), keyEquivalent: "t")
        appNewTabItem.target = self
        appMenu.addItem(appNewTabItem)
        let homeItem = NSMenuItem(title: "Open Vaeltrio Home", action: #selector(openHome), keyEquivalent: "")
        homeItem.target = self
        appMenu.addItem(homeItem)
        appMenu.addItem(.separator())
        let quitItem = NSMenuItem(title: "Quit Vaeltrio", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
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
        fileMenu.addItem(withTitle: "Send to Phone…", action: #selector(sendToPhone), keyEquivalent: "").target = self
        fileMenu.addItem(withTitle: "Snooze Tab…", action: #selector(snoozeCurrentTab), keyEquivalent: "").target = self
        fileMenu.addItem(.separator())
        for item in essentialsCommands {
            fileMenu.addItem(withTitle: item.title + "…", action: item.action, keyEquivalent: "").target = self
        }
        fileMenu.addItem(.separator())
        fileMenu.addItem(withTitle:"Save Highlight", action:#selector(saveHighlight), keyEquivalent:"").target = self
        fileMenu.addItem(withTitle:"Cite This Page…", action:#selector(citePage), keyEquivalent:"").target = self
        fileMenu.addItem(withTitle:"Tab Cleanup…", action:#selector(cleanTabs), keyEquivalent:"").target = self
        for (title, action, key) in [("Research Sidebar", #selector(toggleResearch), "e"),
                                     ("Research Canvas", #selector(showCanvas), "y"),
                                     ("Smart Tab Groups…", #selector(smartGroups), "u"),
                                     ("Toggle Focus Mode", #selector(toggleFocusMode), "f"),
                                     ("Cycle Tab Layout", #selector(cycleLayout), "b"),
                                     ("Performance", #selector(showPerformance), "p")] {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
            item.keyEquivalentModifierMask = [.command, .shift]
            item.target = self
            fileMenu.addItem(item)
        }
        let commandsItem = NSMenuItem(title: "Vaeltrio Command Center", action: #selector(showOrbitPalette), keyEquivalent: "k")
        commandsItem.target = self
        fileMenu.addItem(commandsItem)
        let saveTrailItem = NSMenuItem(title: "Save Current Space as Trail…", action: #selector(saveCurrentSpaceAsTrail), keyEquivalent: "")
        saveTrailItem.target = self
        fileMenu.addItem(saveTrailItem)
        fileMenu.addItem(withTitle: "Toggle Caelvyr", action: #selector(toggleAssistant), keyEquivalent: "j").target = self
        let lens = fileMenu.addItem(withTitle: "Explain Selection with Lens", action: #selector(explainSelection), keyEquivalent: "j")
        lens.target = self
        lens.keyEquivalentModifierMask = [.command, .shift]
        let trailsItem = NSMenuItem(title: "Open Vaeltrio Trails…", action: #selector(showSavedTrails), keyEquivalent: "")
        trailsItem.target = self
        fileMenu.addItem(trailsItem)
        fileMenu.addItem(withTitle: "Toggle Split View", action: #selector(toggleLiveSplit), keyEquivalent: "\\").target = self
        let compareItem = NSMenuItem(title: "Compare Open Pages…", action: #selector(showComparePages), keyEquivalent: "c")
        compareItem.keyEquivalentModifierMask = [.command, .shift]
        compareItem.target = self
        fileMenu.addItem(compareItem)
        fileMenu.addItem(.separator())
        let morphItem = NSMenuItem(title: "Vaeltrio Morph", action: #selector(showMorph), keyEquivalent: "m")
        morphItem.keyEquivalentModifierMask = [.command, .shift]
        morphItem.target = self
        fileMenu.addItem(morphItem)
        let dimensionItem = NSMenuItem(title: "Vaeltrio Dimension", action: #selector(showDimension), keyEquivalent: "d")
        dimensionItem.keyEquivalentModifierMask = [.command, .shift]
        dimensionItem.target = self
        fileMenu.addItem(dimensionItem)
        for (title, action, key) in [("Memory Map", #selector(showMemory), "i"),
                                     ("Study Mode", #selector(showStudy), ""),
                                     ("Watchlist", #selector(showWatches), "")] {
            let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
            item.keyEquivalentModifierMask = [.command, .shift]
            item.target = self
            fileMenu.addItem(item)
        }
        let treeItem = NSMenuItem(title: "Rabbit Holes", action: #selector(showTree), keyEquivalent: "h")
        treeItem.keyEquivalentModifierMask = [.command, .shift]
        treeItem.target = self
        fileMenu.addItem(treeItem)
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
        let reopenItem = NSMenuItem(title: "Tab Rewind — Reopen Closed Tab", action: #selector(reopenClosedTab), keyEquivalent: "t")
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
                ("Customize Space…", #selector(customizeSpace)),
                ("New Space…", #selector(addSpace)),
                ("Rename Current Space…", #selector(renameSpace)),
                ("Delete Current Space…", #selector(removeSpace))
            ] {
                let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
                item.target = self
                item.isEnabled = title != "Delete Current Space…" || flowState.spaces.count > 1
                menu.addItem(item)
            }
            menu.addItem(.separator())
            for (title, action) in [
                ("Snoozed Tabs…", #selector(showSnoozedTabs)),
                ("Space Time Machine…", #selector(showTimeMachine)),
                ("Save Checkpoint", #selector(saveCheckpoint)),
                ("Save Current Space as Trail…", #selector(saveCurrentSpaceAsTrail)),
                ("Open Vaeltrio Trails…", #selector(showSavedTrails))
            ] {
                let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
                item.target = self
                menu.addItem(item)
            }
        } else if menu === bookmarksMenu {
            menu.removeAllItems()
            let addItem = NSMenuItem(title: isCurrentPageBookmarked ? "Remove Bookmark" : "Bookmark This Page", action: #selector(toggleCurrentBookmark), keyEquivalent: "d")
            addItem.target = self
            addItem.isEnabled = currentBookmarkURL != nil
            menu.addItem(addItem)
            let shortcut = NSMenuItem(title: shortcutAction, action: #selector(toggleShortcut), keyEquivalent: "")
            shortcut.target = self
            shortcut.isEnabled = shortcutURL != nil
            menu.addItem(shortcut)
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
            menu.addItem(withTitle: "Recall…", action: #selector(showRecall), keyEquivalent: "").target = self
            let recording = NSMenuItem(title: "Remember Progress and Checkpoints", action: #selector(toggleContinuity), keyEquivalent: "")
            recording.target = self
            recording.state = continuityEnabled ? .on : .off
            menu.addItem(recording)
            let clearItem = NSMenuItem(title: "Clear History and Checkpoints", action: #selector(clearHistory), keyEquivalent: "")
            clearItem.target = self
            clearItem.isEnabled = true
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
        guard let tab = selectedTab, !tab.isInternalPage, let url = tab.pageURL,
              ["https", "http"].contains(url.scheme?.lowercased() ?? "") else { return nil }
        return url
    }

    private var isCurrentPageBookmarked: Bool {
        guard let url = currentBookmarkURL else { return false }
        return bookmarks.contains { $0.url == url.absoluteString }
    }

    private func updateBookmarkButton() {
        let url = currentBookmarkURL
        phoneButton?.isEnabled = url.map(PhoneLink.allowed) == true
        bookmarkButton?.isEnabled = url != nil
        bookmarkButton?.image = NSImage(
            systemSymbolName: isCurrentPageBookmarked ? "star.fill" : "star",
            accessibilityDescription: isCurrentPageBookmarked ? "Remove bookmark" : "Bookmark this page"
        )
        bookmarkButton?.toolTip = isCurrentPageBookmarked ? "Remove bookmark" : "Bookmark this page"
        bookmarkButton?.contentTintColor = isCurrentPageBookmarked ? activeAccent : .secondaryLabelColor
    }

    @objc private func toggleCurrentBookmark() {
        guard let tab = selectedTab, let url = currentBookmarkURL else { return }
        if let existing = bookmarks.firstIndex(where: { $0.url == url.absoluteString }) {
            bookmarks.remove(at: existing)
        } else {
            let title = tab.loadedView?.title?.trimmingCharacters(in: .whitespacesAndNewlines)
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
        alert.messageText = "Manage Vaeltrio Bookmarks"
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
        let ids = Set(bookmarks.map(\.id))
        var changed = false
        for index in flowState.spaces.indices {
            guard var style = flowState.spaces[index].appearance,
                  style.shortcuts.contains(where: { !ids.contains($0) }) else { continue }
            style.shortcuts.removeAll { !ids.contains($0) }
            flowState.spaces[index].appearance = style
            changed = true
        }
        if changed {
            refreshDashboards()
            scheduleSessionSave()
        }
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
        syncVisits()
        guard let data = try? JSONEncoder().encode(history) else { return }
        UserDefaults.standard.set(data, forKey: Self.historyDefaultsKey)
    }

    @objc private func openHistoryEntry(_ sender: NSMenuItem) {
        guard let entry = sender.representedObject as? HistoryEntry, let tab = selectedTab else { return }
        openSessionEntry(entry.sessionEntry, in: tab)
    }

    @objc private func clearHistory() {
        do { try continuity.clear() }
        catch { showFlowAlert("Couldn’t clear saved progress", detail: error.localizedDescription) }
        for tab in tabs {
            tab.resumeAddress = nil
            tab.homeReading = nil
        }
        trees.removeAll()
        tabs.forEach { $0.visitID = nil }
        recentlyClosedBySpace.removeAll()
        recentlyClosedTabs.removeAll()
        history.removeAll()
        shortcutIcons.removeAllObjects()
        saveHistory()
        refreshDashboards()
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
        if split.contains(tab.id) { window.makeFirstResponder(tab.webView) }
    }

    @objc private func closeTabFromButton(_ sender: NSButton) {
        closeTab(id: sender.identifier?.rawValue)
    }

    @objc private func closeSelectedTab() {
        if canvas?.closeIfKey() == true { return }
        closeTab(id: selectedTabID?.uuidString)
    }

    private func closeTab(id: String?, snoozing: Bool = false) {
        guard let tab = tab(id: id), let index = tabs.firstIndex(where: { $0.id == tab.id }) else { return }
        if !snoozing && continuityEnabled && tab.sessionEntry.kind != .home {
            snapshotCurrentSpace()
            captureCheckpoint(.close)
        }
        let wasSelected = tab.id == selectedTabID
        let survivor = split.other(tab.id)
        if survivor != nil { split.close() }
        if !snoozing && tab.sessionEntry.kind != .home {
            let state = tab.sleepState ?? (tab.sessionEntry.kind == .website && tab.loadedView?.isLoading == false
                && tab.loadedView?.url?.absoluteString == tab.sessionEntry.value ? tab.loadedView?.interactionState : nil)
            recentlyClosedTabs.insert(ClosedTab(entry: tab.sessionEntry, state: state, pinned: tab.isPinned, visitID: tab.visitID), at: 0)
            if recentlyClosedTabs.count > 12 { recentlyClosedTabs.removeLast() }
        }
        animateTabChange()
        tabBar.removeArrangedSubview(tab.itemView)
        tab.itemView.removeFromSuperview()
        tab.loadedView?.navigationDelegate = nil
        tab.loadedView?.uiDelegate = nil
        tab.loadedView?.stopLoading()
        tabs.remove(at: index)
        clearSingletonGroups()
        if tabs.isEmpty { _ = createTab() }
        else if let survivor, let other = tabs.first(where: { $0.id == survivor }) { selectTab(other) }
        else if wasSelected { selectTab(tabs[min(index, tabs.count - 1)]) }
        scheduleSessionSave()
        if !snoozing && flowState.activeSpace?.snoozed != nil { wakeDueTabs() }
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
        tab.visitID = nil
        openSessionEntry(SessionEntry(kind: .home, value: nil), in: tab)
    }

    @objc private func navigateFromAddressField(_ sender: NSSearchField) {
        guard let tab = selectedTab else { return }
        if addressPopover?.isShown == true { addressPopover.performClose(nil) }
        let input = sender.stringValue
        window.makeFirstResponder(nil)
        navigate(input, in: tab)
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
        (webView as? InsightWebView)?.hideTools()
        if selectedTab?.loadedView === webView { assistant.reset(); desktopBridge.invalidate(); essentials.invalidatePage() }
        else if let tab = tab(for: webView), split.contains(tab.id) { desktopBridge.invalidate() }
        updateNavigationButtons()
        if let tab = tab(for: webView) {
            tab.descriptionPreview = nil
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
        paintHighlights(tab)
        if tab.pendingHighlight == nil, continuityEnabled, let address = tab.resumeAddress,
           address == webView.url?.absoluteString, let mark = continuity.reading(for: address) {
            ReadingTracker.restore(mark, in: webView)
        }
        tab.resumeAddress = nil
        tab.pendingHighlight = nil
        tab.sleepingTitle = nil
        tab.lastAccent = webView.themeColor
        if tab.isInternalPage { tab.visitID = nil }
        if !tab.isInternalPage, let url = webView.url,
           ["https", "http"].contains(url.scheme?.lowercased() ?? "") {
            tab.sessionEntry = SessionEntry(kind: .website, value: url.absoluteString)
            let title = webView.title?.trimmingCharacters(in: .whitespacesAndNewlines)
            let tree = trees[flowState.activeSpaceID] ?? DiscoveryTree()
            trees[flowState.activeSpaceID] = tree
            tab.visitID = tree.visit(webView, from: tab.visitID)
            recordHistory(for: tab.sessionEntry, title: title.flatMap { $0.isEmpty ? nil : $0 } ?? url.host ?? url.absoluteString)
            rememberColor(webView, url: url)
            let description = #"document.querySelector('meta[name="description" i],meta[property="og:description"]')?.content?.trim().slice(0,180)"#
            webView.evaluateJavaScript(description, in: nil, in: .defaultClient) { [weak tab, weak webView] result in
                guard let tab, let webView, tab.loadedView === webView, webView.url == url,
                      case .success(let value) = result, let text = value as? String, !text.isEmpty else { return }
                tab.descriptionPreview = text
                tab.button.toolTip = [webView.title, text, url.host].compactMap { $0 }.joined(separator: "\n")
            }
            scheduleSessionSave()
        }
        if !tab.isInternalPage, let url = webView.url {
            let rules = MorphController.remembered(for: url)
            if !rules.isEmpty { MorphController.apply(rules, to: webView, pageURL: url) }
        }
        updateTab(tab)
        loadFavicon(for: tab)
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
            tab.button.image = NSImage(systemSymbolName: tab.sessionEntry.kind == .search ? "magnifyingglass" : "sparkle", accessibilityDescription: "Vaeltrio page")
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
                    if let host = pageURL.host?.lowercased(), let data = SpaceHome.iconPNG(icon) {
                        self.shortcutIcons.setObject(data as NSString, forKey: host as NSString)
                    }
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
        if navigationAction.navigationType == .linkActivated, let url = navigationAction.request.url,
           GhostPreview.canPeek(url, flags: navigationAction.modifierFlags),
           let source = tab(for: webView), webView.window != nil,
           source.id == selectedTabID || split.contains(source.id) {
            decisionHandler(.cancel)
            ghost.quickPeek(url, in: webView) { [weak self, weak source] link in
                self?.openBranch(link, parent: source?.visitID)
            }
            return
        }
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
            if navigationAction.targetFrame?.isMainFrame == true, let tab = tab(for: webView) {
                tab.isInternalPage = false
                tab.sessionEntry = SessionEntry(kind: .website, value: url.absoluteString)
                scheduleSessionSave()
            }
            decisionHandler(.allow)
        } else if scheme == "about" && url.absoluteString == "about:blank" {
            if navigationAction.targetFrame?.isMainFrame == true { tab(for: webView)?.isInternalPage = true }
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
        let child = createTab(select: false, loadImmediately: false)
        child.visitID = tab(for: webView)?.visitID
        attachWebView(to: child, configuration: configuration)
        child.hasLoaded = true
        selectTab(child)
        return child.webView
    }
}

extension AppDelegate {
    private var activeAccent: NSColor {
        guard UserDefaults.standard.bool(forKey: Velocity.themeKey),
              let color = selectedTab?.lastAccent?.usingColorSpace(.deviceRGB),
              color.saturationComponent > 0.18, color.alphaComponent > 0.4, selectedTab?.isInternalPage == false else { return SpaceHome.tint(currentStyle.accent) }
        return NSColor(calibratedHue: color.hueComponent, saturation: min(0.8, max(0.46, color.saturationComponent)),
                       brightness: 0.78, alpha: 1)
    }

    @objc private func cycleLayout() {
        if focusMode { toggleFocusMode(); return }
        var style = currentStyle
        style.layout = (layoutMode + 1) % 3
        applyStyle(style)
    }

    private func applyLayout() {
        let side = !focusMode && layoutMode != 0
        NSLayoutConstraint.deactivate(horizontal + vertical + focusConstraints)
        strip.isHidden = focusMode
        focusHidden.forEach { $0.isHidden = focusMode }
        layoutButton.image = NSImage(systemSymbolName: focusMode ? "arrow.down.right.and.arrow.up.left" : "sidebar.left",
                                     accessibilityDescription: focusMode ? "Exit Focus Mode" : "Cycle tab layout")
        tabBar.orientation = side ? .vertical : .horizontal
        tabBar.alignment = side ? .centerX : .centerY
        tabBar.edgeInsets = side ? NSEdgeInsets(top: 6, left: 0, bottom: 8, right: 0) : NSEdgeInsets(top: 0, left: 6, bottom: 0, right: 6)
        scrollTabs.hasHorizontalScroller = !side
        scrollTabs.hasVerticalScroller = side
        scrollTabs.autohidesScrollers = true
        strip.material = side ? .sidebar : .titlebar
        sidebarWidth.constant = layoutMode == 2 ? 68 : 240
        for tab in tabs { sizeTab(tab) }
        NSLayoutConstraint.activate(focusMode ? focusConstraints : (side ? vertical : horizontal))
        layoutButton.toolTip = (layoutMode == 0 ? "Show vertical tabs" : layoutMode == 1 ? "Collapse sidebar" : "Show horizontal tabs") + " · ⇧⌘B"
        if focusMode { layoutButton.toolTip = "Exit Focus Mode · ⇧⌘F" }
        scrollTabs.contentView.scroll(to: .zero)
    }

    private func sizeTab(_ tab: BrowserTab) {
        let compact = layoutMode == 2
        let pageContext = FlowDraggableTabButton.context(url: tab.pageURL,
            search: tab.sessionEntry.kind == .search ? tab.sessionEntry.value : nil, sleeping: tab.isSleeping)
        let context = tab.group.map { "◆ " + $0 + " · " + pageContext } ?? pageContext
        (tab.button as? FlowDraggableTabButton)?.subtitle = compact || tab.isPinned ? "" : context
        tab.button.setAccessibilityHelp(context)
        tab.button.imagePosition = compact ? .imageOnly : .imageLeading
        tab.button.alignment = compact ? .center : .left
        if compact {
            if tab.itemView.arrangedSubviews.contains(tab.closeButton) {
                tab.itemView.removeArrangedSubview(tab.closeButton)
                tab.closeButton.removeFromSuperview()
            }
        } else if !tab.itemView.arrangedSubviews.contains(tab.closeButton) {
            tab.itemView.addArrangedSubview(tab.closeButton)
        }
        let width: CGFloat = compact ? 38 : (tab.isPinned ? 44 : 178)
        tab.button.constraints.first { $0.firstAttribute == .width && $0.secondItem == nil }?.constant = width
        tab.itemView.constraints.first { $0.firstAttribute == .width && $0.secondItem == nil }?.constant = width + (compact ? 4 : 30)
    }

    private func reveal(_ tab: BrowserTab) {
        DispatchQueue.main.async { [weak self, weak tab] in
            guard let self, let tab, self.selectedTab === tab else { return }
            self.window.contentView?.layoutSubtreeIfNeeded()
            tab.itemView.scrollToVisible(tab.itemView.bounds)
        }
    }

    @objc private func showPerformance() {
        velocityPanel.show(anchor: performanceButton, metrics: { [weak self] in
            guard let self else { return (0,0,0) }
            let loaded = self.tabs.filter(\.hasLoaded).count
            let sleeping = self.tabs.filter(\.isSleeping).count
            return (loaded, sleeping, self.tabs.count - loaded - sleeping)
        }, action: { [weak self] key in
            guard let self else { return }
            if key == "sleepNow" { self.sleepBackground() }
            if key == Velocity.themeKey { self.updateTabStyles() }
        })
    }

    @objc private func sleepIdle() {
        if UserDefaults.standard.bool(forKey: Velocity.sleepKey) { sleepBackground(automatic: true) }
    }

    private func sleepBackground(automatic: Bool = false) {
        for tab in tabs where tab.id != selectedTabID && !split.contains(tab.id) && !tab.isPinned {
            guard let view = tab.loadedView, !view.isLoading,
                  !automatic || Date().timeIntervalSince(tab.idleSince) >= Velocity.idleTime else { continue }
            if tab.isInternalPage {
                // A pristine dashboard can be rebuilt from Space state. Keep any
                // draft, back/forward history, split pane or active page alive.
                guard tab.sessionEntry.kind == .home, let ticket = tab.homeTicket,
                      view.url?.absoluteString == "about:blank", !view.canGoBack, !view.canGoForward else { continue }
                let idle = tab.idleSince
                view.evaluateJavaScript("document.getElementById('query')?.value === ''",in:nil,in:.defaultClient) {
                    [weak self,weak tab,weak view] result in
                    guard let self, let tab, let view, case .success(let isEmpty) = result, isEmpty as? Bool == true,
                          self.tabs.contains(where: { $0 === tab }), tab !== self.selectedTab, !self.split.contains(tab.id),
                          tab.homeTicket == ticket, tab.idleSince == idle, tab.loadedView === view, !tab.isPinned,
                          !view.isLoading, tab.isInternalPage, tab.sessionEntry.kind == .home,
                          view.url?.absoluteString == "about:blank", !view.canGoBack, !view.canGoForward else { return }
                    tab.homeTicket = nil
                    tab.refreshingHome = nil
                    tab.progressObservation = nil
                    tab.titleObservation = nil
                    view.navigationDelegate = nil
                    view.uiDelegate = nil
                    tab.loadedView = nil
                    tab.hasLoaded = false
                }
                continue
            }
            guard let url = view.url, url.absoluteString == tab.sessionEntry.value else { continue }
            let since = tab.idleSince
            view.requestMediaPlaybackState { [weak self, weak tab, weak view] state in
                guard let self, let tab, let view, state == .none, tab.loadedView === view else { return }
                view.evaluateJavaScript(Velocity.safeToSleep, in: nil, in: .defaultClient) { [weak self, weak tab, weak view] result in
                    guard let self, let tab, let view, case .success(let value) = result, value as? Bool == true,
                          self.tabs.contains(where: { $0 === tab }), self.selectedTab !== tab, !self.split.contains(tab.id),
                          !tab.isPinned, tab.idleSince == since, tab.loadedView === view,
                          !view.isLoading, view.url == url, view.cameraCaptureState == .none,
                          view.microphoneCaptureState == .none, let snapshot = view.interactionState,
                          !self.downloads.contains(where: { $0.state == .waiting || $0.state == .downloading }) else { return }
                    tab.sleepState = snapshot
                    tab.sleepingTitle = view.title ?? tab.button.title
                    tab.progressObservation = nil
                    tab.titleObservation = nil
                    tab.faviconRequestID = nil
                    view.navigationDelegate = nil
                    view.uiDelegate = nil
                    tab.loadedView = nil
                    tab.hasLoaded = false
                    tab.button.image = NSImage(systemSymbolName: "moon.zzz", accessibilityDescription: "Sleeping tab")
                    self.updateTab(tab)
                }
            }
        }
    }
}


extension AppDelegate {
    private var protectionHost: String? {
        ProtectionSettings.host(selectedTab?.loadedView?.url)
    }

    private func refreshProtection() {
        guard let protectionButton else { return }
        let allowed = protectionHost.map(blocker.settings.exceptions.contains) ?? false
        let active = blocker.enabled && !allowed
        let label = blocker.compiling ? "Updating filters…" : blocker.failure != nil ? "Filter update failed" :
            !blocker.enabled ? "Protection off" : allowed ? "Protection paused for this site" : "Protection on"
        let symbol = blocker.failure != nil ? "exclamationmark.shield" : active ? "checkmark.shield.fill" : "shield.slash"
        protectionButton.image = NSImage(systemSymbolName: symbol, accessibilityDescription: label)
        protectionButton.contentTintColor = blocker.failure != nil ? .systemOrange : active ? .systemTeal : .secondaryLabelColor
        protectionButton.toolTip = "\(label) · Ad and tracker blocking"
        protectionButton.isEnabled = !blocker.compiling
    }

    @objc private func showProtection() {
        guard !blocker.compiling, let protectionButton else { return }
        let menu = NSMenu()
        menu.autoenablesItems = false
        func item(_ title: String, _ action: Selector? = nil, checked: Bool = false) -> NSMenuItem {
            let row = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
            row.target = self
            row.isEnabled = action != nil
            row.state = checked ? .on : .off
            return row
        }
        let settings = blocker.settings
        if blocker.failure != nil {
            _ = item("Filters couldn’t update. Try again.", #selector(retryProtection))
        }
        if let host = protectionHost {
            let allow = settings.exceptions.contains(host)
            _ = item(host)
            let toggle = item(allow ? "Resume protection here" : "Allow ads and trackers here", #selector(toggleSiteProtection(_:)))
            toggle.representedObject = host
            toggle.isEnabled = blocker.enabled || allow
            menu.addItem(.separator())
        }
        if blocker.enabled {
            _ = item("Global filters · \(settings.enabledDomainCount) domain rules")
        }
        _ = item("Block ads", #selector(toggleAds), checked: settings.ads)
        _ = item("Block trackers", #selector(toggleTrackers), checked: settings.trackers)
        if !settings.exceptions.isEmpty {
            let submenu = NSMenu()
            for host in settings.exceptions.sorted() {
                let row = submenu.addItem(withTitle: "Remove " + host, action: #selector(toggleSiteProtection(_:)), keyEquivalent: "")
                row.target = self
                row.representedObject = host
            }
            let row = item("Allowed sites (\(settings.exceptions.count))")
            row.isEnabled = true
            row.submenu = submenu
        }
        menu.addItem(.separator())
        _ = item("Changes take effect on the next page load")
        if protectionHost != nil { _ = item("Reload this page", #selector(reloadPage)) }
        menu.popUp(positioning: nil, at: NSPoint(x: 0, y: protectionButton.isFlipped ? protectionButton.bounds.maxY : 0), in: protectionButton)
    }

    @objc private func retryProtection() { blocker.retry() }

    @objc private func toggleAds() {
        var settings = blocker.settings
        settings.ads.toggle()
        blocker.apply(settings)
    }

    @objc private func toggleTrackers() {
        var settings = blocker.settings
        settings.trackers.toggle()
        blocker.apply(settings)
    }

    @objc private func toggleSiteProtection(_ sender: NSMenuItem) {
        guard let host = sender.representedObject as? String else { return }
        var settings = blocker.settings
        if settings.exceptions.remove(host) == nil { settings.exceptions.insert(host) }
        blocker.apply(settings)
    }
}

private extension AppDelegate {
    var essentialsCommands: [(title: String, detail: String, symbol: String, action: Selector)] {
        [
            ("Fill Login", "Autofill a saved password for this site", "key", #selector(fillLogin)),
            ("Save Login", "Add a username and password to Keychain", "key.fill", #selector(saveLogin)),
            ("Remove Login", "Delete a saved password for this site", "trash", #selector(removeLogin)),
            ("Import Bookmarks", "Safari or Chrome HTML export", "bookmark", #selector(importBookmarks)),
            ("Import Passwords", "Safari, Chrome or 1Password CSV", "square.and.arrow.down", #selector(importPasswords))
        ]
    }

    func loginAction(_ action: EssentialsUI.Action) {
        essentials.manage(action) { [weak self] in
            guard let tab = self?.selectedTab, !tab.isInternalPage else { return nil }
            return tab.loadedView
        }
    }

    @objc func fillLogin() { loginAction(.fill) }
    @objc func saveLogin() { loginAction(.add) }
    @objc func removeLogin() { loginAction(.remove) }
    @objc func importPasswords() { essentials.importPasswords() }

    @objc func importBookmarks() {
        essentials.importBookmarks(existing: Set(bookmarks.map(\.url))) { [weak self] entries in
            guard let self else { return 0 }
            var seen = Set(self.bookmarks.map(\.url))
            let start = self.bookmarks.count
            for (title, url) in entries where seen.insert(url).inserted {
                self.bookmarks.append(Bookmark(id: UUID(), title:title, url:url))
            }
            self.saveBookmarks()
            self.updateBookmarkButton()
            return self.bookmarks.count - start
        }
    }
}

private extension AppDelegate {
    @objc func toggleFocusMode() {
        focusMode.toggle()
        ghost.dismiss()
        if !assistant.isHidden { assistantWidth.constant = focusMode ? 0 : 318 }
        if researchHost != nil { assistantWidth.constant = focusMode ? 0 : 318 }
        researchHost?.isHidden = focusMode
        applyLayout()
        if !focusMode, let tab = selectedTab { reveal(tab) }
    }

    func researchCandidates() -> [ResearchCanvas.Candidate] {
        tabs.compactMap { tab in
            guard !tab.isInternalPage, let view = tab.loadedView, !view.isLoading,
                  view.configuration.websiteDataStore.isPersistent, let url = view.url,
                  DesktopAction.source(url) != nil else { return nil }
            return .init(title:view.title ?? url.host ?? "Source", url:url, view:view)
        }
    }

    @objc func showCanvas() { research().show() }

    func research() -> ResearchCanvas {
        if let canvas { return canvas }
        let space = flowState.activeSpaceID
        let board = ResearchCanvas(name:flowState.activeSpace?.name ?? "My Space", file:ResearchCanvas.location(space))
        board.candidates = { [weak self] in self?.researchCandidates() ?? [] }
        board.open = { [weak self] address in
            guard let self, self.flowState.activeSpaceID == space else { return }
            self.window.makeKeyAndOrderFront(nil)
            if let existing = self.tabs.first(where: { $0.pageURL == address }) { self.selectTab(existing) }
            else { self.openBranch(address,parent:nil) }
        }
        board.share = { [weak self] action, draft in
            guard let self, self.flowState.activeSpaceID == space else { return }
            self.desktopBridge.reviewCanvas(action,draft:draft)
        }
        board.jump = { [weak self] source in self?.jumpToSource(source) }
        board.refreshMarks = { [weak self] address in
            guard let self, self.flowState.activeSpaceID == space else { return }
            for tab in self.tabs where tab.loadedView?.url.flatMap(DesktopAction.source) == address {
                self.paintHighlights(tab, clearing:true)
            }
        }
        canvas = board
        return board
    }

    @objc func addResearchTab(_ sender: NSMenuItem) {
        guard let tab = tab(id:sender.representedObject as? String),
              let candidate = researchCandidates().first(where: { $0.view === tab.loadedView }) else {
            return showFlowAlert("Open this tab first",detail:"Choose a regular website and wait for it to finish loading.")
        }
        showCanvas()
        canvas?.collect([candidate])
    }

    @objc func smartGroups() {
        let rows = tabs.map { tab in
            SmartGroups.Tab(id:tab.id,
                            title:tab.sessionEntry.kind == .search ? tab.sessionEntry.value ?? "" :
                                (tab.loadedView?.title ?? tab.sleepingTitle ?? tab.button.title),
                            host:tab.pageURL?.host, pinned:tab.isPinned || tab.sessionEntry.kind == .home)
        }
        let groups = SmartGroups.suggest(rows)
        let hasLabels = tabs.contains { $0.group != nil }
        guard !groups.isEmpty || hasLabels else {
            return showFlowAlert("No related tabs yet",detail:"Open two unpinned pages with a shared site or title keyword.")
        }
        let alert = NSAlert()
        alert.messageText = "Smart Tab Groups"
        alert.informativeText = "Group related tabs in this Space by site or shared title words. Pinned tabs stay in place. Applying replaces existing labels."
        let scroll = NSScrollView(frame:NSRect(x:0,y:0,width:420,height:min(300,groups.count * 38)))
        scroll.hasVerticalScroller = true
        let list = VelocityStack(frame:NSRect(x:0,y:0,width:396,height:groups.count * 38))
        list.orientation = .vertical
        list.alignment = .leading
        list.spacing = 6
        let checks = groups.map { group in
            let names = rows.filter { group.ids.contains($0.id) }.map(\.title)
            let button = NSButton(checkboxWithTitle:"\(group.label)  ·  \(names.count) tabs",target:nil,action:nil)
            button.toolTip = names.joined(separator:"\n")
            button.state = .on
            list.addArrangedSubview(button)
            return button
        }
        if !groups.isEmpty {
            scroll.documentView = list
            alert.accessoryView = scroll
            alert.addButton(withTitle:"Group Tabs")
        }
        alert.addButton(withTitle:"Cancel").keyEquivalent = "\u{1b}"
        if hasLabels { alert.addButton(withTitle:"Clear Labels") }
        let answer = alert.runModal()
        guard rows.map(\.id) == tabs.map(\.id) else { return }
        if answer == .alertFirstButtonReturn && !groups.isEmpty {
            let chosen = zip(groups,checks).compactMap { $1.state == .on ? $0 : nil }
            guard !chosen.isEmpty else { return }
            let labels = Dictionary(uniqueKeysWithValues: chosen.flatMap { g in g.ids.map { ($0,g.label) } })
            let lookup = Dictionary(uniqueKeysWithValues: tabs.map { ($0.id,$0) })
            tabs = SmartGroups.ordered(rows.map(\.id), groups:chosen).compactMap { lookup[$0] }
            tabs.forEach { $0.group = labels[$0.id] }
        } else if hasLabels && answer == (groups.isEmpty ? .alertSecondButtonReturn : .alertThirdButtonReturn) {
            tabs.forEach { $0.group = nil }
        } else { return }
        refreshTabStripOrder()
        if let tab = selectedTab { reveal(tab) }
    }
}

private extension AppDelegate {
    func appearance(for space: FlowSpaceState?) -> SpaceAppearance {
        space?.appearance ?? SpaceAppearance(layout: UserDefaults.standard.integer(forKey: Velocity.layoutKey)).validated
    }

    var currentStyle: SpaceAppearance { appearance(for: flowState.activeSpace) }

    func applyStyle(_ value: SpaceAppearance, replacedPhoto: Bool = false) {
        guard let index = flowState.spaces.firstIndex(where: { $0.id == flowState.activeSpaceID }) else { return }
        let old = currentStyle
        let style = value.validated
        flowState.spaces[index].appearance = style
        if old.scene == 4 && style.scene != 4, let file = SpaceHome.photoURL(flowState.activeSpaceID) {
            try? FileManager.default.removeItem(at: file)
        }
        if replacedPhoto || old.scene != style.scene { dashboardPhoto = nil }
        if layoutMode != style.layout {
            layoutMode = style.layout
            applyLayout()
            if let tab = selectedTab { reveal(tab) }
        }
        if replacedPhoto || old.scene != style.scene || old.accent != style.accent ||
            old.frequent != style.frequent || old.shortcuts != style.shortcuts ||
            old.hideClock != style.hideClock || old.hideShortcuts != style.hideShortcuts || old.hideProgress != style.hideProgress {
            refreshDashboards()
        }
        updateTabStyles()
        scheduleSessionSave()
    }

    @objc func customizeSpace() {
        guard let space = flowState.activeSpace else { return }
        do {
            if let style = try SpaceHome.customize(space, style: currentStyle), flowState.activeSpaceID == space.id {
                applyStyle(style, replacedPhoto: style.scene == 4)
            }
        } catch {
            showFlowAlert("Couldn’t use this photo", detail: error.localizedDescription)
        }
    }

    var shortcutURL: URL? {
        guard let url = currentBookmarkURL, url.user == nil, url.password == nil, url.host != nil else { return nil }
        return url
    }

    var shortcutAction: String {
        if let url = shortcutURL, let saved = bookmarks.first(where: { $0.url == url.absoluteString }),
           currentStyle.shortcuts.contains(saved.id) { return "Unpin from This Space" }
        return "Pin to This Space"
    }

    @objc func toggleShortcut() {
        guard let url = shortcutURL else { return }
        var style = currentStyle
        let existing = bookmarks.first(where: { $0.url == url.absoluteString })
        if let existing, style.shortcuts.contains(existing.id) {
            style.shortcuts.removeAll { $0 == existing.id }
        } else {
            let ids = Set(bookmarks.map(\.id))
            style.shortcuts.removeAll { !ids.contains($0) }
            guard style.shortcuts.count < 6 else {
                showFlowAlert("Six shortcuts pinned", detail: "Unpin a page first or clear your pins in Customize Space.")
                return
            }
            if existing == nil { toggleCurrentBookmark() }
            guard let bookmark = existing ?? bookmarks.last, bookmark.url == url.absoluteString else { return }
            style.shortcuts.append(bookmark.id)
        }
        applyStyle(style)
    }

    func refreshDashboards() {
        for tab in tabs where tab.hasLoaded && tab.isInternalPage && tab.sessionEntry.kind == .home {
            if tab.id == selectedTabID || split.contains(tab.id) { refreshDashboard(tab) }
            else { tab.dashboardStale = true }
        }
    }

    func refreshDashboard(_ tab: BrowserTab) {
        tab.dashboardStale = false
        guard let ticket = tab.homeTicket, tab.webView.url?.absoluteString == "about:blank",
              !tab.webView.isLoading else { return loadDashboard(tab) }
        guard tab.refreshingHome != ticket else { return }
        tab.refreshingHome = ticket
        // Keep unfinished search text local to this tab when switching wallpapers.
        tab.webView.evaluateJavaScript("document.getElementById('query')?.value") { [weak self, weak tab] value, _ in
            guard let tab, tab.refreshingHome == ticket else { return }
            tab.refreshingHome = nil
            guard let self, tab.homeTicket == ticket, tab.isInternalPage,
                  tab.sessionEntry.kind == .home, self.tabs.contains(where: { $0 === tab }),
                  tab.loadedView?.isLoading == false else { return }
            self.loadDashboard(tab, draft: value as? String)
        }
    }

    func loadDashboard(_ tab: BrowserTab, draft: String? = nil) {
        guard let space = flowState.activeSpace else { return }
        let style = currentStyle
        let ticket = UUID()
        tab.homeTicket = ticket
        tab.refreshingHome = nil
        tab.dashboardStale = false
        let pins = style.shortcuts.compactMap { id in
            bookmarks.first(where: { $0.id == id }).map { SpaceHome.Link(title: $0.title, url: $0.url) }
        }
        let recent = style.frequent ? history.compactMap { $0.sessionEntry.kind == .website ? $0.sessionEntry.value : nil } : []
        if style.scene == 4, dashboardPhoto?.id != space.id, let file = SpaceHome.photoURL(space.id),
           let bytes = try? Data(contentsOf: file) {
            dashboardPhoto = (space.id, bytes.base64EncodedString())
        }
        tab.homeReading = currentReading
        let resume = tab.homeReading.map { SpaceHome.Resume(title: $0.title, detail: $0.detail, fraction: $0.fraction) }
        let links = SpaceHome.links(pins: pins, history: recent)
        var icons: [String:String] = [:]
        for link in links {
            guard let host = URL(string: link.url)?.host?.lowercased(),
                  let data = shortcutIcons.object(forKey: host as NSString) else { continue }
            icons[host] = data as String
        }
        let html = SpaceHome.html(space: space.name, style: style, links: links,
                                  ticket: ticket, photo: style.scene == 4 ? dashboardPhoto?.data : nil, draft: draft, resume: resume, snoozed: space.snoozed?.count ?? 0, icons: icons)
        tab.webView.loadHTMLString(html, baseURL: nil)
    }
}

private extension AppDelegate {
    var currentReading: ReadingMark? { continuityEnabled ? continuity.latest : nil }

    func receiveProgress(_ message: WKScriptMessage) {
        guard continuityEnabled, message.frameInfo.isMainFrame, let view = message.webView,
              let tab = tab(for: view), !tab.isInternalPage, !view.isLoading,
              let body = message.body as? [String:Any], let address = body["address"] as? String,
              view.url?.absoluteString == address, ReadingMark.eligible(address),
              let fraction = body["fraction"] as? Double, fraction.isFinite else { return }
        let title = view.title?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        let mark = ReadingMark(address: address, title: String((title.isEmpty ? view.url?.host ?? "Page" : title).prefix(150)),
                               fraction: fraction, seconds: body["seconds"] as? Double, date: Date())
        continuity.record(mark)
    }

    func resumeReading(_ mark: ReadingMark) {
        guard continuityEnabled, let current = continuity.reading(for: mark.address) else { return }
        if let tab = tabs.first(where: { $0.pageURL?.absoluteString == current.address }) {
            if tab.loadedView == nil { tab.resumeAddress = current.address }
            selectTab(tab)
        } else if let tab = selectedTab, tab.sessionEntry.kind == .home {
            tab.resumeAddress = current.address
            navigate(current.address, in: tab)
        } else if tabs.count < 40 {
            let tab = createTab(entry: SessionEntry(kind: .website, value: current.address), select: false, loadImmediately: false)
            tab.resumeAddress = current.address
            selectTab(tab)
        } else {
            showFlowAlert("Space tab limit", detail: "Close a tab before resuming this page.")
        }
    }

    func openPeekBeside(_ url: URL, source: WKWebView) {
        guard let original = tab(for: source), original.id == selectedTabID || split.contains(original.id) else { return }
        guard tabs.count < 40 else {
            return showFlowAlert("Space tab limit", detail: "Close a tab before opening another page.")
        }
        let other = createTab(entry: SessionEntry(kind: .website, value: url.absoluteString), select: false, loadImmediately: false)
        other.visitID = original.visitID
        beginSplit(original, other)
        selectTab(other)
    }

    @objc func toggleContinuity() {
        continuityEnabled.toggle()
        UserDefaults.standard.set(!continuityEnabled, forKey: ReadingTracker.disabledKey)
        refreshDashboards()
    }

    @discardableResult
    func captureCheckpoint(_ trigger: ContinuityStore.Trigger) -> Bool {
        guard continuityEnabled, let space = flowState.activeSpace else { return false }
        return continuity.capture(space, layout: layoutMode, trigger: trigger)
    }

    @objc func saveCheckpoint() {
        guard continuityEnabled else {
            return showFlowAlert("Recording is paused", detail: "Turn on Remember Progress and Checkpoints in History.")
        }
        snapshotCurrentSpace()
        guard captureCheckpoint(.manual) else {
            return showFlowAlert("No checkpoint saved", detail: "Open a website or search first. If a page is already open, check free disk space. Private links may be excluded.")
        }
        showFlowAlert("Checkpoint saved", detail: "Open Spaces → Space Time Machine to review or recover your tabs.")
    }

    @objc func showTimeMachine() {
        let points = continuity.checkpoints
        guard !points.isEmpty else {
            return showFlowAlert("No checkpoints in this Space", detail: "Choose Spaces → Save Checkpoint with a website open. Recording can be enabled in History.")
        }
        guard flowState.spaces.count < 8 else {
            return showFlowAlert("All eight Spaces are in use", detail: "Recovery opens a new Space to protect your current tabs. Make room for another Space first.")
        }
        guard let space = flowState.activeSpace else { return }
        let picker = CheckpointPicker(points)
        // NSPopUpButton holds its target weakly during the modal session.
        defer { withExtendedLifetime(picker) {} }
        guard let point = picker.pick(space.name), flowState.activeSpaceID == space.id else { return }
        recover(point, from: space)
    }

    func recover(_ point: SpaceCheckpoint, from space: FlowSpaceState) {
        guard flowState.spaces.count < 8, flowState.activeSpaceID == space.id else { return }
        let copy = point.recovered(name: space.name, appearance: currentStyle)
        flowState.spaces.append(copy)
        switchToSpace(copy.id)
        if flowState.activeSpaceID != copy.id { flowState.spaces.removeAll { $0.id == copy.id } }
    }
}

private extension AppDelegate {
    @objc func sendToPhone() {
        guard let tab = selectedTab, let view = tab.loadedView, let url = currentBookmarkURL, PhoneLink.allowed(url) else {
            return showFlowAlert("Choose a web page", detail: "Use a regular web address without login credentials or private access parameters.")
        }
        func present(_ time: Double?) {
            let panel = PhonePanel(url: url, seconds: time)
            withExtendedLifetime(panel) { panel.show() }
        }
        guard PhoneLink.supportsTime(url) else { return present(nil) }
        let script = """
        (() => {
          const v = document.querySelector('video');
          return v && Number.isFinite(v.duration) && !document.querySelector('.ad-showing') ? v.currentTime : 0;
        })()
        """
        view.evaluateJavaScript(script, in: nil, in: .defaultClient) { [weak self, weak view, weak tab] result in
            guard let self, let view, let tab, self.selectedTab === tab, tab.loadedView === view, view.url == url else { return }
            present((try? result.get()) as? Double)
        }
    }

    @objc func snoozeCurrentTab() {
        if let tab = selectedTab { askToSnooze(tab) }
    }

    @objc func snoozeFromMenu(_ item: NSMenuItem) {
        if let tab = tab(id: item.representedObject as? String) { askToSnooze(tab) }
    }

    func askToSnooze(_ tab: BrowserTab) {
        guard tab.sessionEntry.kind != .home, let value = tab.sessionEntry.value else {
            return showFlowAlert("Choose a page to snooze", detail: "Open a website or search first.")
        }
        guard (flowState.activeSpace?.snoozed?.count ?? 0) < SnoozedTab.limit else {
            return showFlowAlert("Snoozed tab limit", detail: "Wake or remove a tab in Spaces → Snoozed Tabs first.")
        }
        let picker = SnoozePicker()
        let title = tab.loadedView?.title ?? tab.sleepingTitle ?? value
        guard let date = withExtendedLifetime(picker, { picker.choose(title) }),
              tabs.contains(where: { $0 === tab }), tab.sessionEntry.value == value else { return }
        if !scheduleTab(tab, until: date) {
            showFlowAlert("Tab kept open", detail: "Choose a future time and a regular website or search. Check free disk space if the problem continues.")
        }
    }

    @discardableResult
    func scheduleTab(_ tab: BrowserTab, until date: Date) -> Bool {
        guard tabs.contains(where: { $0 === tab }),
              let index = flowState.spaces.firstIndex(where: { $0.id == flowState.activeSpaceID }) else { return false }
        snapshotCurrentSpace()
        var next = flowState
        guard next.spaces[index].snooze(tab.id, until: date, now: Date()), saveScheduledTabs(next) else { return false }
        flowState = next
        closeTab(id: tab.id.uuidString, snoozing: true)
        snapshotCurrentSpace()
        scheduleWakeTimer()
        refreshDashboards()
        return true
    }

    func scheduleWakeTimer(retry: Bool = false) {
        wakeTimer?.invalidate()
        wakeTimer = nil
        let earliest = flowState.spaces.compactMap { space -> Date? in
            guard space.tabs.count < 40 else { return nil }
            return space.snoozed?.first?.wake
        }.min()
        guard let earliest else { return }
        let timer = Timer(fireAt: max(earliest, Date().addingTimeInterval(retry ? 60 : 0.25)), interval: 0,
                          target: self, selector: #selector(checkWakeTimes(_:)), userInfo: nil, repeats: false)
        timer.tolerance = 1
        RunLoop.main.add(timer, forMode: .default)
        wakeTimer = timer
    }

    @objc func checkWakeTimes(_ event: Any) { wakeDueTabs() }

    func wakeDueTabs(now: Date = Date(), only id: UUID? = nil) {
        guard !tabs.isEmpty else { return }
        if !flowState.spaces.contains(where: { $0.snoozed != nil }) { return scheduleWakeTimer() }
        snapshotCurrentSpace()
        var next = flowState
        var active = [FlowTabState]()
        var changed = false
        for index in next.spaces.indices {
            let current = next.spaces[index].id == next.activeSpaceID
            if !current && id != nil { continue }
            let restored = next.spaces[index].wakeSnoozed(at: now, only: id)
            if !restored.isEmpty { changed = true }
            if current { active = restored }
        }
        guard changed else {
            scheduleWakeTimer()
            if id != nil && tabs.count >= 40 {
                showFlowAlert("Space is full", detail: "The tab stays scheduled until there’s room. Close a tab to free a slot.")
            }
            return
        }
        guard saveScheduledTabs(next) else {
            scheduleWakeTimer(retry: true)
            if id != nil { showFlowAlert("Couldn’t wake this tab", detail: "The tab is still scheduled. Check available disk space.") }
            return
        }
        flowState = next
        for saved in active {
            let entry = SessionEntry(kind: SessionEntry.Kind(rawValue: saved.kind) ?? .home, value: saved.value)
            let tab = createTab(entry: entry, select: false, loadImmediately: false, id: saved.id, pinned: saved.pinned)
            tab.group = saved.group
            tab.resumeAddress = saved.kind == "website" ? saved.value : nil
            tab.button.title = saved.title.isEmpty ? saved.value ?? "Returned tab" : saved.title
            updateTab(tab, refreshStyles: false)
            if id == tab.id { selectTab(tab) }
        }
        scheduleWakeTimer()
        if !active.isEmpty {
            clearSingletonGroups()
            updateTabStyles()
            refreshDashboards()
        }
    }

    @objc func showSnoozedTabs() {
        guard let queue = flowState.activeSpace?.snoozed, !queue.isEmpty else {
            return showFlowAlert("No snoozed tabs here", detail: "Right-click a website tab and choose Snooze Tab to bring it back later.")
        }
        let menu = NSMenu(title: "Snoozed Tabs")
        let heading = NSMenuItem(title: "Snoozed in " + (flowState.activeSpace?.name ?? "this Space"), action: nil, keyEquivalent: "")
        heading.isEnabled = false
        menu.addItem(heading)
        menu.addItem(.separator())
        let formatter = DateFormatter()
        formatter.doesRelativeDateFormatting = true
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        for row in queue {
            let title = row.tab.title.isEmpty || row.tab.title == "📌" ? row.tab.value ?? "Tab" : row.tab.title
            let time = row.wake <= Date() ? "Waiting for room" : formatter.string(from: row.wake)
            let item = NSMenuItem(title: "\(String(title.prefix(42)))   ·   \(time)", action: nil, keyEquivalent: "")
            item.toolTip = row.tab.value
            let actions = NSMenu()
            for (label, selector) in [("Wake Now", #selector(wakeOne(_:))),
                                      ("Change Time…", #selector(rescheduleOne(_:))),
                                      ("Remove from Snoozed Tabs", #selector(removeOne(_:)))] {
                let command = actions.addItem(withTitle: label, action: selector, keyEquivalent: "")
                command.target = self
                command.representedObject = row.tab.id
            }
            item.submenu = actions
            menu.addItem(item)
        }
        menu.popUp(positioning: nil, at: NSEvent.mouseLocation, in: nil)
    }

    @objc func wakeOne(_ sender: NSMenuItem) {
        if let id = sender.representedObject as? UUID { wakeDueTabs(only: id) }
    }

    @objc func rescheduleOne(_ sender: NSMenuItem) {
        guard let id = sender.representedObject as? UUID,
              let row = flowState.activeSpace?.snoozed?.first(where: { $0.tab.id == id }) else { return }
        let picker = SnoozePicker()
        guard let date = withExtendedLifetime(picker, { picker.choose(row.tab.title, current: row.wake) }) else { return }
        guard date > Date() else { return showFlowAlert("Choose a future time", detail: "The original wake time hasn’t changed.") }
        changeScheduledTab(id, until: date)
    }

    @objc func removeOne(_ sender: NSMenuItem) {
        if let id = sender.representedObject as? UUID { changeScheduledTab(id, until: nil) }
    }

    func changeScheduledTab(_ id: UUID, until date: Date?) {
        snapshotCurrentSpace()
        guard let index = flowState.spaces.firstIndex(where: { $0.id == flowState.activeSpaceID }),
              var queue = flowState.spaces[index].snoozed, let i = queue.firstIndex(where: { $0.tab.id == id }) else { return }
        if let date { queue[i].wake = date } else { queue.remove(at: i) }
        var next = flowState
        next.spaces[index].snoozed = queue.isEmpty ? nil : queue.sorted { $0.wake < $1.wake }
        guard saveScheduledTabs(next) else { return showFlowAlert("Schedule unchanged", detail: "Check available disk space.") }
        flowState = next
        scheduleWakeTimer()
        refreshDashboards()
    }
}

// MARK: - Research sidebar and passage navigation
private extension AppDelegate {
    func closeResearch() {
        guard let host = researchHost else { return }
        host.removeFromSuperview()
        researchHost = nil
        assistantWidth.constant = 0
    }

    @objc func toggleResearch() {
        if researchHost == nil { openResearch() } else { closeResearch() }
    }

    func openResearch() {
        if focusMode { toggleFocusMode() }
        if !assistant.isHidden { toggleAssistant() }
        guard researchHost == nil, let parent = assistant.superview else { return }
        let model = research()
        guard model.canSave else { return model.show() }
        let panel = InsightPanel(model:model, tint:Color(nsColor:SpaceHome.tint(currentStyle.accent)), close:{ [weak self] in self?.closeResearch() },
                                  cite:{ [weak self] in self?.citePage() })
        let host = NSHostingView(rootView:panel)
        host.sizingOptions = []
        host.translatesAutoresizingMaskIntoConstraints = false
        parent.addSubview(host)
        assistantWidth.constant = 318
        NSLayoutConstraint.activate([
            host.topAnchor.constraint(equalTo:assistant.topAnchor),
            host.trailingAnchor.constraint(equalTo:assistant.trailingAnchor),
            host.bottomAnchor.constraint(equalTo:assistant.bottomAnchor),
            host.widthAnchor.constraint(equalToConstant:318)
        ])
        researchHost = host
    }

    func researchResults(_ term: String) -> [OrbitCommandPaletteController.Item] {
        let model = research()
        var items: [OrbitCommandPaletteController.Item] = []
        if !model.board.notes.isEmpty && model.board.notes.localizedStandardContains(term) {
            items.append(.init(title:"Space notes",detail:String(model.board.notes.prefix(90)),symbol:"note.text") {
                [weak self, weak model] in
                guard let self, let model, self.canvas === model else { return }
                self.openResearch()
            })
        }
        for source in model.board.matching(term).prefix(3) {
            let text = source.note.localizedStandardContains(term) ? source.note : source.excerpt
            items.append(.init(title:String(text.prefix(65)),detail:"Research · " + String(source.title.prefix(65)),
                               symbol:source.anchor == nil ? "books.vertical" : "highlighter") { [weak self, weak model] in
                guard let self, let model, self.canvas === model else { return }
                self.jumpToSource(source)
            })
        }
        return items
    }

    func currentResearchPage() -> ResearchCanvas.Candidate? {
        researchCandidates().first { $0.view === selectedTab?.loadedView }
    }

    @objc func saveHighlight() {
        guard let page = currentResearchPage(), let address = DesktopAction.source(page.url) else {
            return showFlowAlert("Select text on a website",detail:"Wait until the page finishes loading.")
        }
        let model = research()
        guard model.canSave else { return model.show() }
        page.view.evaluateJavaScript(InsightWeb.capture,in:nil,in:.defaultClient) { [weak self, weak model] result in
            guard let self, let model, self.canvas === model, self.currentResearchPage()?.view === page.view,
                  page.view.url == page.url else { return }
            guard case .success(let value) = result, let parts = value as? [String:String],
                  let quote = parts["quote"], let before = parts["before"], let after = parts["after"] else {
                return self.showFlowAlert("Couldn’t save the selection",
                    detail:"Select up to 2,500 characters of distinctive text in the main page, outside forms and editors.")
            }
            let anchor = ResearchBoard.Anchor(before:before,after:after,color:self.currentStyle.accent)
            model.highlight(.init(title:String(page.title.prefix(160)),address:address,excerpt:quote,anchor:anchor))
            self.openResearch()
        }
    }

    @objc func citePage() {
        guard let page = currentResearchPage(), let address = DesktopAction.source(page.url) else {
            return showFlowAlert("Open a website first",detail:"Wait for a regular webpage to finish loading.")
        }
        page.view.evaluateJavaScript(InsightWeb.metadata,in:nil,in:.defaultClient) { [weak self] result in
            guard self?.currentResearchPage()?.view === page.view, page.view.url == page.url else { return }
            let fields = (try? result.get() as? [String:String]) ?? [:]
            func field(_ name: String, _ fallback: String = "") -> String {
                guard let text = fields[name], !text.isEmpty else { return fallback }
                return text
            }
            CitationEditor(.init(author:field("author"),title:field("title",page.title),
                                 site:field("site",page.url.host ?? ""), year:field("year"),address:address)).present()
        }
    }

    func jumpToSource(_ source: ResearchBoard.Source) {
        guard let url = URL(string:source.address), DesktopAction.source(url) == source.address else { return }
        if source.anchor == nil { return research().open(url) }
        guard research().board.highlights.contains(where: { $0.id == source.id }) else { return }
        window.makeKeyAndOrderFront(nil)
        let tab: BrowserTab
        if let current = selectedTab, current.pageURL.flatMap(DesktopAction.source) == source.address {
            tab = current
        } else if let existing = tabs.first(where: { $0.pageURL == url }) {
            tab = existing
        } else if tabs.count < 40 {
            tab = createTab(entry:.init(kind:.website,value:source.address),select:false,loadImmediately:false)
        } else {
            return showFlowAlert("Space tab limit",detail:"Close a tab to open another page.")
        }
        tab.pendingHighlight = source.id
        tab.resumeAddress = nil
        selectTab(tab)
        if tab.webView.url.flatMap(DesktopAction.source) == source.address, !tab.webView.isLoading {
            paintHighlights(tab)
            tab.pendingHighlight = nil
        }
    }

    func paintHighlights(_ tab: BrowserTab, clearing: Bool = false) {
        guard !tab.isInternalPage, let view = tab.loadedView, view.configuration.websiteDataStore.isPersistent,
              let url = view.url, let address = DesktopAction.source(url) else { return }
        let target = tab.pendingHighlight
        let model = research()
        let marks = model.board.highlights.filter { $0.address == address }
        guard clearing || !marks.isEmpty || target != nil else { return }
        let args: [String:Any] = ["expected":url.absoluteString, "items":InsightWeb.payload(marks),
                                 "target":target?.uuidString ?? "", "colors":SpaceHome.accents]
        view.callAsyncJavaScript(InsightWeb.paint,arguments:args,in:nil,in:.defaultClient) {
            [weak self, weak tab, weak view, weak model] result in
            guard let self, let tab, let model, self.canvas === model, self.selectedTab === tab,
                  let view, tab.loadedView === view, view.url == url, let target else { return }
            if case .success(let found) = result, found as? Bool == true { return }
            guard model.board.highlights.contains(where: { $0.id == target }) else { return }
            model.status = "Couldn’t locate that passage. The original highlight is saved here."
            self.openResearch()
        }
    }
}

// MARK: - Review-only cleanup
private extension AppDelegate {
    func cleanupSuggestions() -> [TabCleanup.Suggestion] {
        TabCleanup.suggestions(tabs.compactMap { tab in
            guard !tab.isInternalPage, let address = tab.pageURL?.absoluteString,
                  address == tab.sessionEntry.value, let url = tab.pageURL, DesktopAction.source(url) != nil else { return nil }
            let keep = tab === selectedTab || tab.isPinned || split.contains(tab.id) || tab.loadedView?.isLoading == true
            return .init(id:tab.id,address:address,protected:keep,idleSince:tab.idleSince)
        })
    }

    func canClean(_ suggestion: TabCleanup.Suggestion) async -> Bool {
        guard let tab = tabs.first(where: { $0.id == suggestion.id }),
              cleanupSuggestions().contains(suggestion),
              !downloads.contains(where: { $0.state == .waiting || $0.state == .downloading }) else { return false }
        guard let view = tab.loadedView else { return true }
        let idle = tab.idleSince
        let check = "(\(Velocity.safeToSleep)) && !document.querySelector('form, [role=textbox]')"
        guard let safe = try? await view.evaluateJavaScript(check,in:nil,contentWorld:.defaultClient) as? Bool,
              safe, tab.loadedView === view, tab.idleSince == idle, view.cameraCaptureState == .none,
              view.microphoneCaptureState == .none, cleanupSuggestions().contains(suggestion) else { return false }
        return true
    }

    @objc func cleanTabs() {
        let space = flowState.activeSpaceID
        Task { @MainActor in
            var options: [TabCleanup.Suggestion] = []
            for suggestion in cleanupSuggestions() {
                if await canClean(suggestion) { options.append(suggestion) }
            }
            guard flowState.activeSpaceID == space else { return }
            guard !options.isEmpty else {
                return showFlowAlert("No tabs to clean up",detail:"No eligible duplicates or tabs idle for an hour in this Space.")
            }
            let alert = NSAlert()
            alert.messageText = "Review tabs to close"
            alert.informativeText = "Only duplicates are checked by default. Check any other tabs you want to close. Save unsaved work first."
            let list = VelocityStack(frame:NSRect(x:0,y:0,width:420,height:options.count * 30))
            list.orientation = .vertical
            list.alignment = .leading
            let checks = options.map { entry in
                let title = tabs.first(where: { $0.id == entry.id })?.button.title ?? ""
                let label = (entry.duplicate ? "Duplicate" : "Idle 1h+") + "  ·  " + title + "  ·  " + (URL(string:entry.address)?.host ?? "")
                let button = NSButton(checkboxWithTitle:label,target:nil,action:nil)
                button.state = entry.duplicate ? .on : .off
                button.lineBreakMode = .byTruncatingTail
                button.widthAnchor.constraint(equalToConstant:410).isActive = true
                button.toolTip = entry.address
                list.addArrangedSubview(button)
                return button
            }
            let scroll = NSScrollView(frame:NSRect(x:0,y:0,width:440,height:min(320,options.count * 30)))
            scroll.documentView = list
            scroll.hasVerticalScroller = true
            alert.accessoryView = scroll
            alert.addButton(withTitle:"Close Selected")
            alert.addButton(withTitle:"Cancel")
            guard alert.runModal() == .alertFirstButtonReturn else { return }
            for (candidate,button) in zip(options,checks) where button.state == .on {
                if await canClean(candidate), flowState.activeSpaceID == space {
                    closeTab(id:candidate.id.uuidString)
                }
            }
        }
    }
}
