import AppKit
import CryptoKit
import WebKit

struct ProtectionSettings: Codable, Equatable {
    var ads = true
    var trackers = true
    var exceptions = Set<String>()

    static func host(_ url: URL?) -> String? {
        guard let url, ["http", "https"].contains(url.scheme),
              let host = url.host?.lowercased(), !host.isEmpty,
              host.utf8.allSatisfy({ (97...122).contains($0) || (48...57).contains($0) || $0 == 45 || $0 == 46 })
        else { return nil }
        return host
    }

    // One rule per domain keeps the regular expressions within WebKit's supported subset.
    static let advertisers = """
    doubleclick.net googlesyndication.com googleadservices.com googletagservices.com
    adservice.google.com ads.yahoo.com advertising.com adsystem.com amazon-adsystem.com
    adnxs.com adform.net adsrvr.org adroll.com adzerk.net adtech.de adtechus.com
    pubmatic.com rubiconproject.com openx.net openx.com criteo.com criteo.net
    casalemedia.com indexww.com smartadserver.com serving-sys.com lijit.com
    taboola.com outbrain.com revcontent.com mgid.com zergnet.com media.net
    bidswitch.net bidr.io sharethrough.com yieldmo.com yieldlab.net yieldmanager.com
    33across.com sovrn.com adyoulike.com teads.tv teads.com gumgum.com triplelift.com
    districtm.io contextweb.com spotxchange.com spotx.tv springserve.com innovid.com
    freewheel.tv fwmrm.net adition.com adscale.de adsafeprotected.com doubleverify.com
    moatads.com aniview.com adtelligent.com seedtag.com smartclip.net undertone.com
    ezoic.net ezoic.com adthrive.com mediavine.com adpushup.com buysellads.com
    carbonads.net ads-twitter.com ads.linkedin.com ads.pinterest.com ads.tiktok.com
    ads.reddit.com adserver.yahoo.com ads.pubmatic.com adnxs-simple.com
    adservice.google.co.uk adsrvr.io adcolony.com applovin.com unityads.unity3d.com
    adzerk.com ads.youtube.com advertising.yahoo.com
    popads.net popcash.net propellerads.com exoclick.com trafficjunky.net
    """
    static let analytics = """
    google-analytics.com analytics.google.com scorecardresearch.com quantserve.com
    bat.bing.com analytics.twitter.com static.ads-twitter.com
    tracking.taboola.com log.pinterest.com analytics.pinterest.com
    hotjar.com hotjar.io clarity.ms fullstory.com mouseflow.com luckyorange.com
    mixpanel.com amplitude.com api.segment.io cdn.segment.com heap.io heapanalytics.com
    chartbeat.com chartbeat.net parsely.com newrelic.com nr-data.net demdex.net
    omtrdc.net bluekai.com krxd.net mathtag.com rlcdn.com agkn.com tapad.com
    id5-sync.com eyeota.net liadm.com bat.bing.com analytics.tiktok.com
    snap.licdn.com pixel.wp.com pixel.quantserve.com mc.yandex.ru
    """
    static let slots = """
    ins.adsbygoogle, [id^="div-gpt-ad-"], iframe[id^="google_ads_iframe_"],
    iframe[src*="doubleclick.net/"], [data-ad-client^="ca-pub-"], [data-ad-slot],
    .ad-banner, .advertisement, .ad-container, .ad-wrapper, .ad-slot,
    .ad-unit, .sponsored-ad, .taboola-widget, .OUTBRAIN, #ad-banner, #ad_container
    """

    var enabledDomainCount: Int {
        let lists = [ads ? Self.advertisers : "", trackers ? Self.analytics : ""]
        return Set(lists.flatMap { $0.split(whereSeparator: \.isWhitespace) }).count
    }

    func json() throws -> String {
        var rules = [[String: Any]]()
        func add(_ trigger: [String: Any], _ action: [String: String]) {
            rules.append(["trigger": trigger, "action": action])
        }
        func block(_ domains: String) {
            for domain in domains.split(whereSeparator: \.isWhitespace) {
                let name = domain.replacingOccurrences(of: ".", with: "\\.")
                add(["url-filter": "^https?://([^/:]+\\.)?" + name + "[:/]",
                     "load-type": ["third-party"]], ["type": "block"])
            }
        }
        if ads {
            block(Self.advertisers)
            for path in ["ads", "adserver"] {
                add(["url-filter": "^https?://[^/]+/" + path + "/", "load-type": ["third-party"],
                     "resource-type": ["image", "script", "media"]], ["type": "block"])
            }
            add(["url-filter": ".*"], ["type": "css-display-none", "selector": Self.slots.replacingOccurrences(of: "\n", with: " ")])
        }
        if trackers {
            block(Self.analytics)
            for pattern in ["^https?://www\\.facebook\\.com/tr[/?]", "^https?://connect\\.facebook\\.net/[^/]+/fbevents\\.js"] {
                add(["url-filter": pattern, "load-type": ["third-party"]], ["type": "block"])
            }
        }
        if !exceptions.isEmpty {
            let patterns = exceptions.sorted().map { "^https?://" + $0.replacingOccurrences(of: ".", with: "\\.") + "[:/]" }
            add(["url-filter": ".*", "if-top-url": patterns], ["type": "ignore-previous-rules"])
        }
        return String(decoding: try JSONSerialization.data(withJSONObject: rules, options: .sortedKeys), as: UTF8.self)
    }
}

@MainActor
final class ContentBlocker {
    static let shared = ContentBlocker()
    private let key = "Vaeltrio.Protection.v1"
    private let controllers = NSHashTable<WKUserContentController>.weakObjects()
    private var active: WKContentRuleList?
    private(set) var settings = ProtectionSettings()
    private(set) var compiling = false
    private(set) var failure: String?
    private var pendingRetry: ProtectionSettings?

    func retry() { apply(pendingRetry ?? settings) }
    var changed: (() -> Void)?

    func start(_ ready: @escaping () -> Void) {
        let saved = UserDefaults.standard.data(forKey: key).flatMap { try? JSONDecoder().decode(ProtectionSettings.self, from: $0) }
        apply(saved ?? ProtectionSettings(), completion: ready)
    }

    func install(in config: WKWebViewConfiguration) {
        let controller = config.userContentController
        guard !controllers.contains(controller) else { return }
        controllers.add(controller)
        if let active { controller.add(active) }
    }

    func apply(_ desired: ProtectionSettings, completion: @escaping () -> Void = {}) {
        guard !compiling else { return }
        compiling = true
        changed?()
        func finish(_ list: WKContentRuleList?, error: Error? = nil) {
            compiling = false
            failure = error?.localizedDescription
            pendingRetry = error == nil ? nil : desired
            if error == nil {
                for controller in controllers.allObjects {
                    if let active { controller.remove(active) }
                    if let list { controller.add(list) }
                }
                if let previous = active?.identifier, previous != list?.identifier {
                    WKContentRuleListStore.default()?.removeContentRuleList(forIdentifier: previous) { _ in }
                }
                active = list
                settings = desired
                UserDefaults.standard.set(try? JSONEncoder().encode(settings), forKey: key)
            }
            changed?()
            completion()
        }
        guard desired.ads || desired.trackers else { return finish(nil) }
        do {
            let json = try desired.json()
            let hash = SHA256.hash(data: Data(json.utf8)).map { String(format: "%02x", $0) }.joined()
            guard let store = WKContentRuleListStore.default() else {
                return finish(nil, error: CocoaError(.fileReadUnknown))
            }
            let id = "Vaeltrio-Protection-" + hash
            store.lookUpContentRuleList(forIdentifier: id) { cached, _ in
                if let cached { finish(cached); return }
                store.compileContentRuleList(forIdentifier: id, encodedContentRuleList: json) { list, error in
                    guard let list else { finish(nil, error: error ?? CocoaError(.fileReadCorruptFile)); return }
                    finish(list)
                }
            }
        } catch { finish(nil, error: error) }
    }

    var enabled: Bool { active != nil }
}
