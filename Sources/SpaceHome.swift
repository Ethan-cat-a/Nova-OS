import AppKit
import ImageIO
import UniformTypeIdentifiers

enum SpaceHome {
    static let accents = ["7457df","2869cb","007e79","b45423","af467e","485367"]
    static func tint(_ index: Int) -> NSColor {
        let hex = Int(accents[accents.indices.contains(index) ? index : 0], radix:16)!
        return NSColor(srgbRed: CGFloat(hex >> 16)/255, green: CGFloat((hex >> 8) & 255)/255,
                       blue: CGFloat(hex & 255)/255, alpha:1)
    }

    static func photoURL(_ id: UUID) -> URL? {
        FlowStore.applicationSupportURL?.deletingLastPathComponent()
            .appendingPathComponent("Wallpapers").appendingPathComponent(id.uuidString + ".jpg")
    }

    // Decode at display resolution, normalize orientation and omit original metadata.
    static func storePhoto(from source: URL, to file: URL) throws {
        let options: [CFString:Any] = [kCGImageSourceThumbnailMaxPixelSize: 1920,
                                      kCGImageSourceCreateThumbnailFromImageAlways: true,
                                      kCGImageSourceCreateThumbnailWithTransform: true]
        guard let image = CGImageSourceCreateWithURL(source as CFURL, nil),
              let preview = CGImageSourceCreateThumbnailAtIndex(image, 0, options as CFDictionary),
              let jpeg = NSBitmapImageRep(cgImage:preview).representation(using:.jpeg, properties:[.compressionFactor:0.82])
        else { throw CocoaError(.fileReadCorruptFile) }
        try FileManager.default.createDirectory(at:file.deletingLastPathComponent(), withIntermediateDirectories:true, attributes:[.posixPermissions:0o700])
        try jpeg.write(to:file,options:.atomic)
    }

    // Rasterize icons already fetched for tabs. The dashboard never contacts a favicon service.
    @MainActor static func iconPNG(_ icon: NSImage) -> String? {
        guard let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: 64, pixelsHigh: 64,
            bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
            colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0),
              let context = NSGraphicsContext(bitmapImageRep: rep) else { return nil }
        NSGraphicsContext.saveGraphicsState()
        NSGraphicsContext.current = context
        context.imageInterpolation = .high
        icon.draw(in: NSRect(x: 0, y: 0, width: 64, height: 64), from: .zero, operation: .copy, fraction: 1)
        NSGraphicsContext.restoreGraphicsState()
        return rep.representation(using: .png, properties: [:])?.base64EncodedString()
    }

    struct Link: Codable, Equatable {
        let title: String
        let url: String
    }

    static func links(pins: [Link], history: [String]) -> [Link] {
        var result: [Link] = []
        var used = Set<String>()
        func append(_ link: Link) {
            guard result.count < 6, let url = URL(string:link.url), let host = url.host, !host.isEmpty,
                  ["http","https"].contains(url.scheme?.lowercased() ?? ""), url.user == nil, url.password == nil,
                  used.insert(url.absoluteString).inserted else { return }
            result.append(Link(title:String(link.title.prefix(60)),url:url.absoluteString))
        }
        pins.forEach(append)
        var counts = [String:Int](), order = [String]()
        for address in history.prefix(100) {
            guard let url = URL(string:address), url.scheme == "https", let host = url.host?.lowercased(),
                  host.contains("."), url.user == nil, url.password == nil, url.port == nil else { continue }
            if counts[host] == nil { order.append(host) }
            counts[host,default:0] += 1
        }
        for host in order.sorted(by: { counts[$0]! > counts[$1]! }) where counts[host]! > 1 {
            if !result.contains(where: { URL(string:$0.url)?.host == host }) {
                append(Link(title:host.hasPrefix("www.") ? String(host.dropFirst(4)) : host,url:"https://" + host + "/"))
            }
        }
        for (title,host) in [("Google","www.google.com"),("YouTube","www.youtube.com"),("GitHub","github.com"),
                             ("Wikipedia","en.wikipedia.org"),("Drive","drive.google.com"),("Gmail","mail.google.com")] {
            if !result.contains(where: { URL(string:$0.url)?.host == host }) {
                append(Link(title:title,url:"https://" + host + "/"))
            }
        }
        return result
    }

    struct Resume: Encodable {
        let title: String
        let detail: String
        let fraction: Double
    }

    static func html(space: String, style: SpaceAppearance, links: [Link], ticket: UUID, photo: String?, draft: String? = nil, resume: Resume? = nil,
                     snoozed: Int = 0, icons: [String:String] = [:]) -> String {
        struct Settings: Encodable {
            let space: String
            let style: SpaceAppearance
            let links: [Link]
            let ticket: String
            let photo: String?
            let accents: [String]
            let draft: String?
            let resume: Resume?
            let snoozed: Int
            let icons: [String:String]
        }
        let payload = Settings(space:space, style:style.validated, links:links,ticket:ticket.uuidString,photo:photo,accents:accents,draft:draft,resume:resume,snoozed:snoozed,icons:icons)
        let bytes = try! JSONEncoder().encode(payload)
        let json = String(decoding:bytes,as:UTF8.self).replacingOccurrences(of:"<",with:"\\u003c")
        return page.replacingOccurrences(of:"__SPACE_DATA__",with:json)
    }

    static let page = #"""
<!doctype html><html lang="en"><head>
<meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src 'unsafe-inline'; style-src 'unsafe-inline'; img-src data:; form-action 'none'; base-uri 'none'">
<meta name="referrer" content="no-referrer"><title>New Tab — Vaeltrio</title>
<style>
*{box-sizing:border-box}body{margin:0;color:white;font:14px -apple-system,system-ui,sans-serif;background:#141532;min-height:100vh;display:grid;grid-template-rows:auto 1fr auto;--glass:#14153052;--line:#ffffff30;-webkit-font-smoothing:antialiased}
#sky,#photo{position:fixed;inset:0;width:100%;height:100%;z-index:-1}#photo{background-position:center;background-size:cover}
button,a,input{font:inherit;color:inherit}button,a{cursor:pointer;transition:background .18s,transform .18s}button{background:none;border:0;padding:0}a{text-decoration:none}button:focus-visible,a:focus-visible{outline:3px solid white;outline-offset:3px}
header,footer{display:flex;justify-content:space-between;align-items:center;padding:24px 30px;gap:10px}header strong{display:flex;align-items:center;gap:10px;font-size:18px;font-weight:620;letter-spacing:-.6px}svg{display:block;flex:none}
.pill{display:inline-flex;align-items:center;justify-content:center;gap:8px;background:var(--glass);border:1px solid var(--line);padding:10px 15px;border-radius:22px;font-size:13px;font-weight:510;-webkit-backdrop-filter:blur(16px)}
.pill:hover{background:#ffffff32}.pill span{max-width:25vw;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}
main{margin:auto;width:min(640px,90vw);text-align:center;padding:8px 0 5vh}
time{font-size:clamp(64px,10vw,108px);font-variant-numeric:tabular-nums;letter-spacing:-.066em;font-weight:480;line-height:1.04;text-shadow:0 2px 36px #17204336}
#date{font-size:16px;font-weight:510;letter-spacing:.06em;margin:6px 0 32px;text-shadow:0 2px 6px #0004}
form{display:flex;align-items:center;gap:13px;background:#fffffff5;color:#595c72;border:1px solid #fff9;border-radius:100px;padding:8px 9px 8px 21px;box-shadow:0 10px 42px #15153935}
form:focus-within{box-shadow:0 0 0 4px #ffffff40,0 12px 42px #10103038}input{flex:1;min-width:0;color:#1f2134;outline:none;border:none;background:transparent;font-size:16px}input::placeholder{color:#74758a}form button{background:var(--accent);color:white;padding:11px;border-radius:50%}
nav{display:grid;grid-template-columns:repeat(6,minmax(0,1fr));margin:28px auto 0;max-width:566px;gap:8px}
nav a{display:flex;flex-direction:column;align-items:center;gap:9px;min-width:0;padding:7px 0;border-radius:14px}nav a:hover,form button:hover{transform:translateY(-3px)}nav a:hover{background:#fff2}
.tile{display:grid;place-items:center;background:#fffffff2;color:var(--accent);font-size:22px;font-weight:700;border-radius:17px;width:52px;height:52px;box-shadow:0 6px 24px #100c3530}
nav small{border-radius:8px;text-shadow:0 1px 5px #000a;max-width:100%;overflow:hidden;text-overflow:ellipsis;white-space:nowrap;font-size:12px;font-weight:600}
footer{padding-top:14px}footer div{display:flex;gap:8px}
@media(max-width:560px){header,footer{padding:16px}main{padding-bottom:0}nav{grid-template-columns:repeat(3,minmax(0,1fr));max-width:320px;margin-top:16px}.pill{padding:10px}footer .pill span{display:none}#date{margin-bottom:18px}}
@media(max-height:570px){time{font-size:54px}main{padding-bottom:0}#date{margin-bottom:16px}nav{margin-top:12px}header,footer{padding-block:10px}}
#resume{margin:18px auto 0;position:relative;display:flex;gap:12px;align-items:center;text-align:left;background:#10152d94;border:1px solid #ffffff36;border-radius:16px;padding:12px 16px 14px;width:min(100%,404px);overflow:hidden;backdrop-filter:blur(16px)}
#resume[hidden]{display:none}#resume:hover{background:#10152dc0;transform:translateY(-2px)}
#resume span{flex:1;min-width:0}#resume b,#resume small{display:block;white-space:nowrap;overflow:hidden;text-overflow:ellipsis}#resume small{font-weight:540;color:#ebebfe;font-size:11px;margin-bottom:3px}
#resume b{font-size:14px;font-weight:560}#resume i{position:absolute;bottom:0;left:0;height:3px;background:#dbcfff}
@media(max-height:600px){body:has(#resume:not([hidden])) time{font-size:38px}#resume{margin-top:8px;padding-block:8px 10px}}
[hidden]{display:none!important}
.tile img{width:29px;height:29px;object-fit:contain;border-radius:6px}
#snoozed strong{font:600 11px -apple-system,system-ui;min-width:18px;padding:3px 5px;border-radius:10px;background:#ffffff28}
#snoozed{padding-block:7px}
@media(prefers-color-scheme:dark){
 form{background:#111829bc;border-color:#ffffff47;color:#e4e6f2;backdrop-filter:blur(24px)}
 input{color:white}input::placeholder{color:#c4c9d9}
 form:focus-within{border-color:#ffffff80;box-shadow:0 0 0 3px #ffffff20,0 12px 42px #10103038}
 .pill{background:#10132280}
}
@media(prefers-reduced-motion:reduce){*{transition:none!important;transform:none!important}}
</style></head><body>
<canvas id="sky" aria-hidden="true"></canvas><div id="photo"></div>
<header><strong><svg width="34" height="34" viewBox="0 0 40 40" fill="none"><ellipse cx="20" cy="20" rx="19" ry="8" transform="rotate(-30 20 20)" stroke="white" opacity=".6"/><path d="M10 12Q15 23 20 30Q26 22 30 12" stroke="white" stroke-width="3" stroke-linecap="round"/><circle cx="30" cy="12" r="3" fill="#9ff6eb"/></svg>Vaeltrio</strong>
<button class="pill" data-action="spaces" title="Switch Spaces"><svg width="17" height="17" viewBox="0 0 20 20" stroke="currentColor" fill="none" stroke-width="1.5"><path d="M1 6L10 2L19 6L10 10Z M1 10L10 14L19 10 M1 14L10 18L19 14"/></svg><span id="name"></span>⌄</button></header>
<main><time id="time"></time><div id="date"></div>
<form id="search" role="search"><svg width="21" height="21" viewBox="0 0 24 24" stroke="currentColor" stroke-width="2" fill="none"><circle cx="10" cy="10" r="7"/><path d="M15 15L21 21"/></svg>
<input id="query" placeholder="Search or enter a website" aria-label="Search or enter a website" autocomplete="off" autofocus>
<button aria-label="Go"><svg width="18" height="18" viewBox="0 0 20 20" stroke="currentColor" stroke-width="2" fill="none"><path d="M2 10H17M10 3L17 10L10 17"/></svg></button></form>
<nav id="links" aria-label="Shortcuts"></nav>
<button hidden id="resume"><svg width="23" height="23" viewBox="0 0 24 24" stroke="currentColor" stroke-width="1.6" fill="none"><path d="M6 4Q6 2 8 2H16Q18 2 18 4V21L12 17L6 21Z"/></svg>
<span><small id="progress"></small><b id="reading"></b></span><svg width="18" height="18" viewBox="0 0 18 18" stroke="currentColor" stroke-width="1.7" fill="none"><path d="M6 3L12 9L6 15"/></svg><i id="bar"></i></button></main>
<footer><div><button class="pill" data-action="canvas" aria-label="Research Canvas" title="Research Canvas · ⇧⌘Y"><svg width="16" height="16" viewBox="0 0 18 18" stroke="currentColor" fill="none" stroke-width="1.6"><path d="M2 2V16 M6 2V16 M10 2L16 16"/></svg><span>Canvas</span></button>
<button class="pill" data-action="recall" aria-label="Recall" title="Search local history"><svg width="17" height="17" viewBox="0 0 20 20" stroke="currentColor" fill="none" stroke-width="1.5"><path d="M3 9A7 7 0 1 1 4 14 M1 5L3 9L7 7 M10 5V10L13 12"/></svg><span>Recall</span></button>
<button class="pill" hidden id="snoozed" aria-label="Manage snoozed tabs" title="Manage snoozed tabs"><svg width="16" height="16" viewBox="0 0 18 18" fill="none" stroke="currentColor" stroke-width="1.5"><circle cx="9" cy="9" r="7"/><path d="M9 4v5l3 2"/></svg><span>Snoozed</span><strong id="count"></strong></button></div>
<button class="pill" data-action="customize" aria-label="Customize Space" title="Customize Space"><svg width="16" height="16" viewBox="0 0 18 18" stroke="currentColor" fill="none" stroke-width="1.5"><path d="M1 5H6M10 5H17M1 13H10M14 13H17"/><circle cx="8" cy="5" r="2"/><circle cx="12" cy="13" r="2"/></svg><span>Customize</span></button></footer>
<script>
const config=__SPACE_DATA__,get=id=>document.getElementById(id);
document.body.style.setProperty('--accent','#'+config.accents[config.style.accent]);
get('name').textContent=config.space;
if(config.style.hideClock){get('time').hidden=true;get('date').hidden=true}
get('links').hidden=!!config.style.hideShortcuts;
if(config.snoozed>0){
 get('count').textContent=config.snoozed;
 get('snoozed').hidden=false;
 get('snoozed').dataset.action='snoozed';
 get('snoozed').setAttribute('aria-label','Manage snoozed tabs, '+ config.snoozed);
}
if(config.resume&&!config.style.hideProgress){
 get('reading').textContent=config.resume.title;
 get('progress').textContent=config.resume.detail;
 get('bar').style.width=(config.resume.fraction*100)+'%';
 get('resume').dataset.action='resume';
 get('resume').hidden=false;
}
get('query').value=config.draft||'';
addEventListener('pageshow',()=>window.webkit?.messageHandlers?.spaceHome?.postMessage({ticket:config.ticket,action:'visible'}));
const short=matchMedia('(max-width: 365px)');
function setPrompt(){get('query').placeholder=short.matches?'Search or type URL':'Search or enter a website'}
setPrompt();short.addEventListener('change',setPrompt);
for(const el of document.querySelectorAll('[data-action]'))el.onclick=()=>window.webkit.messageHandlers.spaceHome.postMessage({ticket:config.ticket,action:el.dataset.action});
get('search').onsubmit=e=>{e.preventDefault();const input=get('query').value.trim();if(input)window.webkit.messageHandlers.novaNavigate.postMessage(input)};
const colors={'www.google.com':'#3568cf','www.youtube.com':'#d82637','github.com':'#242538','en.wikipedia.org':'#23212b','drive.google.com':'#168354','mail.google.com':'#cf493b'};
for(const link of config.links){
 const a=document.createElement('a'), tile=document.createElement('span'),caption=document.createElement('small');
 a.href=link.url;a.title=link.title;tile.className='tile';tile.textContent=Array.from(link.title)[0]?.toUpperCase()||'↗';
 tile.style.color=colors[a.hostname]||'';caption.textContent=link.title;
 if(a.hostname==='www.youtube.com')tile.textContent='▶';
 if(a.hostname==='en.wikipedia.org')tile.style.fontFamily='Georgia';
 if(Object.hasOwn(config.icons,a.hostname)){
  const icon=new Image();icon.alt='';
  icon.onload=()=>tile.replaceChildren(icon);
  icon.src='data:image/png;base64,'+config.icons[a.hostname];
 }
 a.append(tile,caption);get('links').append(a);
}
function clock(){
 const now=new Date();
 get('time').textContent=now.toLocaleTimeString([], {hour:'2-digit',minute:'2-digit',hourCycle:'h23'});
 get('date').textContent=now.toLocaleDateString([], {weekday:'long',month:'long',day:'numeric'});
 setTimeout(clock,60020-now.getTime()%60000);
}
if(!config.style.hideClock)clock();
const palettes=[
 ['#111833','#473f88','#a172b3','#ffa689','#7b5d99','#483e79','#272950','#13192f','#ffa082'],
 ['#061b30','#115166','#249c99','#b2e6bd','#327e88','#155163','#103649','#071b2c','#91ffe3'],
 ['#3c244e','#994f79','#e48276','#ffc97d','#a75773','#6a3764','#442853','#231b38','#ffbb77'],
 ['#111623','#2c3749','#69778c','#c7cad2','#67778b','#485669','#2b3545','#101824','#e2efff']
];
function paint(){
 const canvas=get('sky'),w=innerWidth,h=innerHeight,scale=Math.min(devicePixelRatio,1.5,2300/w);
 if(!w||!h)return;
 canvas.width=w*scale;canvas.height=h*scale;
 const c=canvas.getContext('2d'),p=palettes[config.style.scene]||palettes[0];
 c.scale(scale,scale);
 let seed=147;
 const rand=()=>((seed=Math.imul(1664525,seed)+1013904223>>>0)/4294967296);
 const horizon=.756*h, sx=w*.819, sy=h*.604, radius=Math.min(w*.033,h*.054);
 const sky=c.createLinearGradient(0,0,0,horizon);
 [0,.44,.78,1].forEach((x,i)=>sky.addColorStop(x,p[i]));
 c.fillStyle=sky;c.fillRect(0,0,w,h);
 for(let i=0;i<w*h/4500;i++){
  const x=rand()*w,y=rand()*h*.53,r=rand()*.85+.16;
  c.fillStyle='rgba(255,255,255,'+(.18+rand()*.6)+')';
  c.beginPath();c.arc(x,y,r,0,7);c.fill();
 }
 const glow=c.createRadialGradient(sx,sy,radius*.6,sx,sy,radius*6);
 glow.addColorStop(0,p[8]+'ec');glow.addColorStop(.4,p[8]+'75');glow.addColorStop(1,p[8]+'00');
 c.fillStyle=glow;c.fillRect(0,0,w,h);
 c.fillStyle='#fff6dd';c.beginPath();c.arc(sx,sy,radius,0,7);c.fill();
 const lake=c.createLinearGradient(0,horizon,0,h);
 lake.addColorStop(0,p[3]);lake.addColorStop(.17,p[4]);lake.addColorStop(1,p[7]);
 c.fillStyle=lake;c.fillRect(0,horizon,w,h-horizon);
 function ridge(coords,col,base,rough,trees){
   const vals=[];let grain=0;
   for(let i=1;i<coords.length;i++){
    const [x1,y1]=coords[i-1], [x2,y2]=coords[i];
    for(let x=Math.floor(w*x1);x<w*x2;x+=2){
      grain=grain*.78+(rand()-.5)*rough;
      vals.push([x,h*(y1+(y2-y1)*(x/w-x1)/(x2-x1))+grain+Math.sin(x*.095)*rough*.42]);
    }
   }
   c.fillStyle=col;c.beginPath();c.moveTo(0,base*h);
   for(const [x,y] of vals)c.lineTo(x,y);
   c.lineTo(w,base*h);c.closePath();c.fill();
   if(trees)for(const [x,y] of vals){
    const height=(rand()**3*trees+3)*Math.min(1,Math.abs(x/w-.54)*3);
    c.beginPath();c.moveTo(x,y-height);c.lineTo(x-height*.21,y+3);c.lineTo(x+height*.21,y+3);c.fill();
   }
 }
 ridge([[0,.54],[.14,.62],[.21,.58],[.28,.654],[.35,.625],[.53,.71],[.64,.63],[.72,.684],[.78,.66],[.82,.68],[.93,.58],[1,.64]],p[4],.756,3,0);
 ridge([[0,.52],[.09,.467],[.14,.541],[.20,.574],[.255,.65],[.3,.665],[.42,.73],[.57,.75],[.65,.716],[.77,.738],[.845,.685],[.96,.55],[1,.51]],p[5],.756,2,0);
 for(let i=0;i<w*1.35;i++){
   const t=rand(),y=horizon+t*(h-horizon),x=rand()*w;
   c.fillStyle=Math.abs(x-sx)<radius*(.4+rand()*1.6)?'#ffe4c269':'#fff6ed21';
   c.fillRect(x,y,rand()*w*.026+1,rand()*1.2+.3);
 }
 function cape(points,base,color,trees,mirror){
   c.save();if(mirror){c.translate(w,0);c.scale(-1,1)}
   c.beginPath();c.rect(0,0,points.at(-1)[0]*w,base*h);c.clip();
   ridge([...points,[1,base+.02]],color,base,1.2,trees);c.restore();
 }
 cape([[0,.564],[.17,.647],[.24,.708],[.33,.746],[.50,.787]],.787,p[6],10,false);
 cape([[0,.6],[.09,.692],[.15,.729],[.32,.77]],.77,p[6],10,true);
 cape([[0,.67],[.066,.716],[.107,.79],[.23,.835],[.33,.865]],.865,p[7],33,false);
 cape([[0,.68],[.056,.746],[.09,.78],[.20,.827]],.827,p[7],24,true);
 const shade=c.createLinearGradient(0,h*.56,0,h);shade.addColorStop(0,'#10152c00');shade.addColorStop(.34,'#10152c3d');shade.addColorStop(1,'#10152c78');c.fillStyle=shade;c.fillRect(0,0,w,h);
}
if(config.photo){
 get('photo').style.backgroundImage='linear-gradient(#10162c52,#10162c85),url(data:image/jpeg;base64,'+config.photo+')';
 get('sky').remove();
}else{
 let resize;paint();addEventListener('resize',()=>{clearTimeout(resize);resize=setTimeout(paint,110)});
}
</script></body></html>
"""#
}

@MainActor
extension SpaceHome {
    static func customize(_ space: FlowSpaceState, style: SpaceAppearance) throws -> SpaceAppearance? {
        let alert = NSAlert()
        alert.messageText = "Customize \(space.name)"
        alert.informativeText = "Choose how this Space looks when you open a tab."
        alert.addButton(withTitle: "Save")
        alert.addButton(withTitle: "Cancel")
        let panel = NSView(frame: NSRect(x: 0, y: 0, width: 366, height: 283))
        func picker(_ title: String, _ choices: [String], _ index: Int, y: Int) -> NSPopUpButton {
            let label = NSTextField(labelWithString: title)
            label.frame = NSRect(x: 0, y: y + 4, width: 104, height: 20)
            let menu = NSPopUpButton(frame: NSRect(x: 103, y: y, width: 263, height: 28), pullsDown: false)
            menu.addItems(withTitles: choices)
            menu.selectItem(at: index)
            menu.setAccessibilityLabel(title)
            panel.addSubview(label)
            panel.addSubview(menu)
            return menu
        }
        let wallpaper = picker("Wallpaper", ["Dusk", "Aurora", "Sunrise", "Slate", "Current photo", "Choose photo…"], style.scene, y: 250)
        wallpaper.item(at: 4)?.isHidden = style.scene != 4
        let tintMenu = picker("Accent", ["Violet", "Blue", "Jade", "Ember", "Rose", "Graphite"], style.accent, y: 212)
        for (index, item) in tintMenu.itemArray.enumerated() {
            let color = tint(index)
            item.image = NSImage(size: NSSize(width: 16, height: 16), flipped: false) { rect in
                color.setFill()
                NSBezierPath(ovalIn: rect.insetBy(dx: 1, dy: 1)).fill()
                return true
            }
        }
        let layout = picker("Tabs", ["Horizontal", "Sidebar", "Compact sidebar"], style.layout, y: 174)
        func checkbox(_ title: String, _ checked: Bool, y: Int) -> NSButton {
            let control = NSButton(checkboxWithTitle: title, target: nil, action: nil)
            control.frame = NSRect(x: 0, y: y, width: 366, height: 24)
            control.state = checked ? .on : .off
            panel.addSubview(control)
            return control
        }
        let frequent = checkbox("Suggest frequent sites from shared history", style.frequent, y: 138)
        let clear = checkbox("Clear pinned shortcuts (keep bookmarks)", false, y: 108)
        clear.isEnabled = !style.shortcuts.isEmpty
        let clock = checkbox("Show clock and date", style.hideClock != true, y: 71)
        let shortcuts = checkbox("Show shortcuts", style.hideShortcuts != true, y: 41)
        let progress = checkbox("Show Continue Reading", style.hideProgress != true, y: 11)
        alert.accessoryView = panel
        guard alert.runModal() == .alertFirstButtonReturn else { return nil }
        var scene = wallpaper.indexOfSelectedItem
        if scene == 5 {
            let picker = NSOpenPanel()
            picker.allowedContentTypes = [.image]
            picker.prompt = "Use Photo"
            guard picker.runModal() == .OK, let source = picker.url else { return nil }
            guard let destination = photoURL(space.id) else { throw CocoaError(.fileNoSuchFile) }
            try storePhoto(from: source, to: destination)
            scene = 4
        }
        return SpaceAppearance(scene: scene, accent: tintMenu.indexOfSelectedItem,
                               layout: layout.indexOfSelectedItem, frequent: frequent.state == .on,
                               shortcuts: clear.state == .on ? [] : style.shortcuts,
                               hideClock: clock.state != .on, hideShortcuts: shortcuts.state != .on,
                               hideProgress: progress.state != .on)
    }
}
