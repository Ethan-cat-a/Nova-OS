import Foundation

/// Persisted workspace state. No WKWebView, cookies, page body or thumbnail data is saved here.
struct FlowTabState: Codable, Equatable {
    var id: UUID
    var kind: String
    var value: String?
    var title: String
    var pinned: Bool
    var group: String?

    init(id: UUID = UUID(), kind: String = "home", value: String? = nil, title: String = "", pinned: Bool = false, group: String? = nil) {
        self.id = id
        self.kind = kind
        self.value = value
        self.title = title
        self.pinned = pinned
        self.group = group
    }
}

struct FlowSplit: Codable, Equatable {
    let left: UUID
    let right: UUID
    let fraction: Double
}

struct SpaceAppearance: Codable, Equatable {
    var scene = 0
    var accent = 0
    var layout = 0
    var frequent = false
    var shortcuts: [UUID] = []
    var hideClock: Bool?
    var hideShortcuts: Bool?
    var hideProgress: Bool?

    var validated: Self {
        var result = self
        if !(0...4).contains(scene) { result.scene = 0 }
        if !(0...5).contains(accent) { result.accent = 0 }
        if !(0...2).contains(layout) { result.layout = 0 }
        var seen = Set<UUID>()
        result.shortcuts = Array(shortcuts.filter { seen.insert($0).inserted }.prefix(6))
        return result
    }
}

struct FlowSpaceState: Codable, Equatable {
    var id: UUID
    var name: String
    var tabs: [FlowTabState]
    var selectedTabID: UUID?
    var split: FlowSplit?
    var appearance: SpaceAppearance?
    var snoozed: [SnoozedTab]?

    init(id: UUID = UUID(), name: String, tabs: [FlowTabState] = [FlowTabState()], selectedTabID: UUID? = nil) {
        self.id = id
        self.name = name
        self.tabs = tabs
        self.selectedTabID = selectedTabID ?? tabs.first?.id
    }
}

struct FlowState: Codable, Equatable {
    var schemaVersion: Int
    var activeSpaceID: UUID
    var spaces: [FlowSpaceState]

    static func fresh() -> FlowState {
        let initial = FlowSpaceState(name: "My Space")
        return FlowState(schemaVersion: 1, activeSpaceID: initial.id, spaces: [initial])
    }

    var activeSpace: FlowSpaceState? {
        spaces.first(where: { $0.id == activeSpaceID })
    }

    /// Corrupt, oversized, or hostile saved values are rejected before WebKit loads them.
    func normalized() -> FlowState {
        var result: [FlowSpaceState] = []
        var seenSpaceIDs: Set<UUID> = []
        for original in spaces.prefix(8) {
            var space = original
            space.appearance = space.appearance?.validated
            if !seenSpaceIDs.insert(space.id).inserted { space.id = UUID() }
            let cleanedName = String(space.name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(32))
            space.name = cleanedName.isEmpty ? "My Space" : cleanedName
            var seenTabIDs: Set<UUID> = []
            var validated: [FlowTabState] = []
            for originalTab in space.tabs.prefix(40) {
                var tab = originalTab
                if !seenTabIDs.insert(tab.id).inserted { tab.id = UUID() }
                tab.title = String(tab.title.prefix(150))
                switch tab.kind {
                case "home":
                    tab.value = nil
                case "search":
                    guard let value = tab.value, !value.isEmpty, value.utf8.count <= 2048 else { continue }
                case "website":
                    guard let raw = tab.value, let url = URL(string: raw),
                          ["http", "https"].contains(url.scheme?.lowercased() ?? ""),
                          url.host != nil, raw.utf8.count <= 4096 else { continue }
                    tab.value = url.absoluteString
                default:
                    continue
                }
                if let group = tab.group {
                    tab.group = tab.pinned || group.isEmpty || group.count > 80 || group.contains(where: { $0.isNewline }) ? nil : group
                }
                validated.append(tab)
            }
            if validated.isEmpty { validated = [FlowTabState()] }
            space.tabs = FlowOrder.pinnedFirst(validated)
            var occupied = Set(validated.map(\.id))
            let queue = (space.snoozed ?? []).prefix(SnoozedTab.limit).compactMap { row -> SnoozedTab? in
                guard let safe = row.validated, occupied.insert(safe.tab.id).inserted else { return nil }
                return safe
            }.sorted { $0.wake < $1.wake }
            space.snoozed = queue.isEmpty ? nil : queue
            if !space.tabs.contains(where: { $0.id == space.selectedTabID }) {
                space.selectedTabID = space.tabs.first?.id
            }
            if let pair = space.split {
                let ids = Set(validated.map(\.id))
                if pair.left == pair.right || !ids.contains(pair.left) || !ids.contains(pair.right)
                    || (space.selectedTabID != pair.left && space.selectedTabID != pair.right)
                    || !(0.05...0.95).contains(pair.fraction) {
                    space.split = nil
                }
            }
            result.append(space)
        }
        if result.isEmpty { return .fresh() }
        let id = result.contains(where: { $0.id == activeSpaceID }) ? activeSpaceID : result[0].id
        return FlowState(schemaVersion: 1, activeSpaceID: id, spaces: result)
    }
}

enum FlowStore {
    static let key = "NovaOS.FlowSpaces.v1"

    /// File-based storage handles the full 8 x 40 Space quota without UserDefaults size limits.
    /// The old UserDefaults value is retained for migration and rollback compatibility.
    static var applicationSupportURL: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first?.appendingPathComponent("Nova OS", isDirectory: true)
            .appendingPathComponent("flow-spaces-v1.json")
    }

    private static func decoded(_ data: Data?) -> FlowState? {
        guard let data, data.count < 4_000_000,
              let value = try? JSONDecoder().decode(FlowState.self, from: data),
              value.schemaVersion == 1 else { return nil }
        return value.normalized()
    }

    static func load(from defaults: UserDefaults = .standard, fileURL: URL? = nil) -> FlowState? {
        if let fileURL {
            if let current = decoded(try? Data(contentsOf: fileURL, options: .mappedIfSafe)) {
                return current
            }
            // An interrupted or corrupted primary file must not erase the last good snapshot.
            if let backup = decoded(try? Data(contentsOf: fileURL.appendingPathExtension("bak"), options: .mappedIfSafe)) {
                return backup
            }
        }
        return decoded(defaults.data(forKey: key))
    }

    @discardableResult
    static func save(_ state: FlowState, to defaults: UserDefaults = .standard, fileURL: URL? = nil) -> Bool {
        guard let data = try? JSONEncoder().encode(state.normalized()), data.count < 4_000_000 else { return false }
        if let fileURL {
            do {
                try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(),
                                                        withIntermediateDirectories: true)
                if let prior = try? Data(contentsOf: fileURL, options: .mappedIfSafe),
                   decoded(prior) != nil {
                    try? prior.write(to: fileURL.appendingPathExtension("bak"), options: .atomic)
                }
                try data.write(to: fileURL, options: .atomic)
                // Keep the last legacy snapshot where small enough; never block a large file save.
                if data.count < 1_000_000 { defaults.set(data, forKey: key) }
                return true
            } catch {
                return false
            }
        }
        guard data.count < 1_000_000 else { return false }
        defaults.set(data, forKey: key)
        return true
    }
}

/// A named, local snapshot of a research session. Trails preserve page names and URLs,
/// never page contents, cookies, or WebKit snapshots.
struct FlowTrail: Codable, Equatable, Identifiable {
    var id: UUID
    var name: String
    var savedAt: Date
    var tabs: [FlowTabState]
    var selectedTabID: UUID?

    init(id: UUID = UUID(), name: String, savedAt: Date = Date(), tabs: [FlowTabState], selectedTabID: UUID? = nil) {
        self.id = id
        self.name = name
        self.savedAt = savedAt
        self.tabs = tabs
        self.selectedTabID = selectedTabID ?? tabs.first?.id
    }

    func normalized() -> FlowTrail? {
        let cleanName = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(32))
        guard !cleanName.isEmpty else { return nil }

        var seenIDs: Set<UUID> = []
        var cleanTabs: [FlowTabState] = []
        for original in tabs.prefix(40) {
            var tab = original
            if !seenIDs.insert(tab.id).inserted { tab.id = UUID() }
            tab.title = String(tab.title.prefix(150))
            switch tab.kind {
            case "home":
                tab.value = nil
            case "search":
                guard let value = tab.value, !value.isEmpty, value.utf8.count <= 2048 else { continue }
            case "website":
                guard let raw = tab.value, let url = URL(string: raw),
                      ["http", "https"].contains(url.scheme?.lowercased() ?? ""),
                      url.host != nil, raw.utf8.count <= 4096 else { continue }
                tab.value = url.absoluteString
            default:
                continue
            }
            cleanTabs.append(tab)
        }
        guard !cleanTabs.isEmpty else { return nil }
        let selected = cleanTabs.contains(where: { $0.id == selectedTabID }) ? selectedTabID : cleanTabs.first?.id
        return FlowTrail(id: id, name: cleanName, savedAt: savedAt, tabs: FlowOrder.pinnedFirst(cleanTabs), selectedTabID: selected)
    }
}

enum FlowTrailStore {
    static let key = "NovaOS.FlowTrails.v1"

    static var applicationSupportURL: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)
            .first?.appendingPathComponent("Nova OS", isDirectory: true)
            .appendingPathComponent("flow-trails-v1.json")
    }

    private static func normalized(_ trails: [FlowTrail]) -> [FlowTrail] {
        trails.prefix(40).compactMap { $0.normalized() }
    }

    static func load(from defaults: UserDefaults = .standard, fileURL: URL? = nil) -> [FlowTrail] {
        if let fileURL,
           let data = try? Data(contentsOf: fileURL, options: .mappedIfSafe),
           data.count < 4_000_000,
           let saved = try? JSONDecoder().decode([FlowTrail].self, from: data) {
            return normalized(saved)
        }
        guard let data = defaults.data(forKey: key), data.count < 1_000_000,
              let saved = try? JSONDecoder().decode([FlowTrail].self, from: data) else { return [] }
        return normalized(saved)
    }

    @discardableResult
    static func save(_ trails: [FlowTrail], to defaults: UserDefaults = .standard, fileURL: URL? = nil) -> Bool {
        let clean = normalized(trails)
        guard let data = try? JSONEncoder().encode(clean), data.count < 4_000_000 else { return false }
        if let fileURL {
            do {
                try FileManager.default.createDirectory(at: fileURL.deletingLastPathComponent(),
                                                        withIntermediateDirectories: true)
                try data.write(to: fileURL, options: .atomic)
                if data.count < 1_000_000 { defaults.set(data, forKey: key) }
                return true
            } catch {
                return false
            }
        }
        guard data.count < 1_000_000 else { return false }
        defaults.set(data, forKey: key)
        return true
    }
}

enum FlowOrder {
    static func pinnedFirst(_ items: [FlowTabState]) -> [FlowTabState] {
        items.filter(\.pinned) + items.filter { !$0.pinned }
    }

    /// Dragging within the pinned/unpinned group is allowed; crossing the pin boundary
    /// requires an explicit Pin/Unpin action, avoiding accidental loss of pin status.
    static func moved(_ items: [FlowTabState], from movingID: UUID, to targetID: UUID) -> [FlowTabState] {
        guard movingID != targetID,
              let source = items.firstIndex(where: { $0.id == movingID }),
              let target = items.firstIndex(where: { $0.id == targetID }),
              items[source].pinned == items[target].pinned else { return items }
        var modified = items
        let item = modified.remove(at: source)
        modified.insert(item, at: min(target, modified.count))
        return modified
    }

    static func toggledPin(_ items: [FlowTabState], id: UUID) -> [FlowTabState] {
        var updated = items
        guard let idx = updated.firstIndex(where: { $0.id == id }) else { return items }
        updated[idx].pinned.toggle()
        return pinnedFirst(updated)
    }
}

enum FlowOmniRank {
    /// Deterministic local ranking; does not call the network or expose browsing history.
    static func score(title: String, detail: String, query: String) -> Int {
        score(title: title, detail: detail, foldedQuery: query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased())
    }

    static func score(title: String, detail: String, foldedQuery needle: String) -> Int {
        guard !needle.isEmpty else { return 1 }
        let name = title.lowercased()
        if name == needle { return 120 }
        if name.hasPrefix(needle) { return 90 }
        if name.contains(needle) { return 60 }
        let secondary = detail.lowercased()
        if secondary.hasPrefix(needle) { return 50 }
        if secondary.contains(needle) { return 25 }
        return 0
    }
}

/// A scheduled tab is stored alongside its Space, without WebKit or form state.
struct SnoozedTab: Codable, Equatable {
    static let limit = 20
    let tab: FlowTabState
    var wake: Date

    var validated: Self? {
        guard wake.timeIntervalSince1970.isFinite, wake > Date(timeIntervalSince1970: 0),
              wake < Date.distantFuture, let value = tab.value, !value.isEmpty else { return nil }
        var copy = tab
        switch tab.kind {
        case "website":
            guard value.utf8.count <= 4096, let url = URL(string: value),
                  ["https", "http"].contains(url.scheme?.lowercased() ?? ""),
                  url.host?.isEmpty == false, url.user == nil, url.password == nil else { return nil }
            copy.value = url.absoluteString
        case "search":
            guard value.utf8.count <= 2048 else { return nil }
        default: return nil
        }
        copy.title = String(copy.title.prefix(150))
        if let group = copy.group, copy.pinned || group.isEmpty || group.count > 80 || group.contains(where: { $0.isNewline }) {
            copy.group = nil
        }
        return Self(tab: copy, wake: wake)
    }

    static func presets(now: Date, calendar: Calendar = .current) -> [(String, Date)] {
        var options = [("In one hour", now.addingTimeInterval(3600))]
        if let evening = calendar.date(bySettingHour: 20, minute: 0, second: 0, of: now), evening > now {
            options.append(("Tonight at 8 PM", evening))
        }
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: now),
           let morning = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: tomorrow) {
            options.append(("Tomorrow at 9 AM", morning))
        }
        return options
    }
}

extension FlowSpaceState {
    mutating func snooze(_ id: UUID, until date: Date, now: Date) -> Bool {
        guard date > now, (snoozed?.count ?? 0) < SnoozedTab.limit,
              let index = tabs.firstIndex(where: { $0.id == id }),
              let row = SnoozedTab(tab: tabs[index], wake: date).validated else { return false }
        snoozed = ((snoozed ?? []) + [row]).sorted { $0.wake < $1.wake }
        tabs.remove(at: index)
        if tabs.isEmpty { tabs.append(FlowTabState()) }
        if let pair = split, pair.left == id || pair.right == id {
            selectedTabID = pair.left == id ? pair.right : pair.left
            split = nil
        } else if selectedTabID == id {
            selectedTabID = tabs[min(index, tabs.count - 1)].id
        }
        return true
    }

    /// Either take exactly one manual selection, or all due entries that fit.
    mutating func wakeSnoozed(at date: Date, only id: UUID? = nil) -> [FlowTabState] {
        guard let queue = snoozed, !queue.isEmpty else { return [] }
        var waiting = [SnoozedTab]()
        var returned = [FlowTabState]()
        for row in queue {
            guard tabs.count < 40, id.map({ $0 == row.tab.id }) ?? (row.wake <= date) else {
                waiting.append(row)
                continue
            }
            guard let tab = row.validated?.tab, !tabs.contains(where: { $0.id == tab.id }) else { continue }
            tabs.append(tab)
            returned.append(tab)
        }
        tabs = FlowOrder.pinnedFirst(tabs)
        snoozed = waiting.isEmpty ? nil : waiting
        return returned
    }
}
