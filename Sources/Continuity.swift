import Foundation

struct ReadingMark: Codable, Equatable {
    let address: String
    let title: String
    let fraction: Double
    let seconds: Double?
    let date: Date

    var detail: String {
        if let seconds { return String(format: "Resume video · %d:%02d", Int(seconds) / 60, Int(seconds) % 60) }
        return "Continue reading · \(Int((fraction * 100).rounded()))%"
    }

    static func eligible(_ address: String) -> Bool {
        guard address.utf8.count <= 4096, let url = URL(string: address),
              ["http","https"].contains(url.scheme?.lowercased() ?? ""), url.host != nil,
              url.user == nil, url.password == nil, url.fragment == nil,
              let parts = URLComponents(url: url, resolvingAgainstBaseURL: false) else { return false }
        let sensitive = ["token","auth","key","password","signature","session","code","secret"]
        return !(parts.queryItems ?? []).contains { item in
            sensitive.contains { item.name.lowercased().contains($0) }
        }
    }

    var valid: Bool {
        guard Self.eligible(address), fraction.isFinite, (0.01..<0.98).contains(fraction) else { return false }
        guard let seconds else { return true }
        guard let url = URL(string: address), ["www.youtube.com","youtube.com","m.youtube.com"].contains(url.host),
              url.path == "/watch", let parts = URLComponents(url: url, resolvingAgainstBaseURL: false),
              parts.queryItems?.contains(where: { $0.name == "v" && $0.value?.isEmpty == false }) == true else { return false }
        return seconds.isFinite && (5...604800).contains(seconds)
    }
}

struct SpaceCheckpoint: Codable, Equatable {
    let date: Date
    let reason: String
    let tabs: [FlowTabState]
    let selected: UUID?
    let split: FlowSplit?
    let layout: Int

    init?(_ space: FlowSpaceState, layout: Int, date: Date, reason: String) {
        let safe = space.tabs.filter { $0.kind != "website" || ReadingMark.eligible($0.value ?? "") }
        guard safe.contains(where: { $0.kind != "home" }) else { return nil }
        var copy = space
        copy.tabs = safe
        guard let cleaned = FlowState(schemaVersion: 1, activeSpaceID: copy.id, spaces: [copy]).normalized().activeSpace,
              cleaned.tabs.contains(where: { $0.kind != "home" }) else { return nil }
        tabs = cleaned.tabs
        selected = cleaned.selectedTabID
        split = cleaned.split
        self.layout = (0...2).contains(layout) ? layout : 0
        self.date = date
        self.reason = String(reason.prefix(30))
    }

    func matches(_ other: Self) -> Bool {
        tabs == other.tabs && selected == other.selected && split == other.split && layout == other.layout
    }

    func recovered(name: String, appearance: SpaceAppearance) -> FlowSpaceState {
        var ids: [UUID:UUID] = [:]
        let copies = tabs.map { tab -> FlowTabState in
            var copy = tab
            copy.id = UUID()
            ids[tab.id] = copy.id
            return copy
        }
        var space = FlowSpaceState(name: String(("Recovered · " + name).prefix(32)), tabs: copies,
                                   selectedTabID: selected.flatMap { ids[$0] })
        var style = appearance
        style.layout = layout
        // A custom photo belongs to the original Space's UUID.
        if style.scene == 4 { style.scene = 0 }
        space.appearance = style.validated
        if let split, let left = ids[split.left], let right = ids[split.right] {
            space.split = FlowSplit(left: left, right: right, fraction: split.fraction)
        }
        return space
    }
}

/// Local to one Space. Keep reading progress separate from the workspace file
/// so clearing it cannot bring old marks back via FlowStore's recovery backup.
@MainActor
final class ContinuityStore {
    struct Records: Codable {
        var readings: [ReadingMark] = []
        var checkpoints: [SpaceCheckpoint] = []
    }
    static var location: URL? {
        FlowStore.applicationSupportURL?.deletingLastPathComponent().appendingPathComponent("Continuity", isDirectory: true)
    }
    var directory: URL?
    private var active: UUID?
    private var records = Records()
    private var pending: DispatchWorkItem?
    private var dirty = false
    private var lastClose: Date?
    private let lifetime: TimeInterval = 14 * 86400

    var latest: ReadingMark? { records.readings.first { $0.date.timeIntervalSinceNow > -lifetime } }
    var checkpoints: [SpaceCheckpoint] { records.checkpoints.filter { $0.date.timeIntervalSinceNow > -lifetime } }
    func reading(for address: String) -> ReadingMark? {
        records.readings.first { $0.address == address && $0.date.timeIntervalSinceNow > -lifetime }
    }

    private func file(_ id: UUID) -> URL? { directory?.appendingPathComponent(id.uuidString + ".json") }

    func activate(_ id: UUID) {
        guard active != id else { return }
        flush()
        active = id
        lastClose = nil
        records = Records()
        dirty = false
        guard let url = file(id), let data = try? Data(contentsOf: url, options: .mappedIfSafe),
              data.count <= 6_000_000, let saved = try? JSONDecoder().decode(Records.self, from: data) else { return }
        records.readings = saved.readings.prefix(30).filter { $0.valid && $0.date <= Date() }
        records.checkpoints = saved.checkpoints.prefix(20).compactMap { point in
            guard point.date <= Date() else { return nil }
            var seed = FlowSpaceState(name: "", tabs: point.tabs, selectedTabID: point.selected)
            seed.split = point.split
            return SpaceCheckpoint(seed, layout: point.layout, date: point.date, reason: point.reason)
        }
        prune()
        flush()
    }

    private func prune() {
        let old = records.readings.count + records.checkpoints.count
        records.readings.removeAll { $0.date.timeIntervalSinceNow <= -lifetime }
        records.checkpoints.removeAll { $0.date.timeIntervalSinceNow <= -lifetime }
        if old != records.readings.count + records.checkpoints.count { dirty = true }
    }

    func record(_ mark: ReadingMark) {
        guard active != nil else { return }
        if !mark.valid && !records.readings.contains(where: { $0.address == mark.address }) { return }
        records.readings.removeAll { $0.address == mark.address }
        if mark.valid { records.readings.insert(mark, at: 0) }
        records.readings = Array(records.readings.prefix(30))
        dirty = true
        if pending == nil {
            let work = DispatchWorkItem { [weak self] in self?.flush() }
            pending = work
            DispatchQueue.main.asyncAfter(deadline: .now() + 2, execute: work)
        }
    }

    enum Trigger: String { case automatic = "Automatic", close = "Before closing tabs", manual = "Saved by you" }

    @discardableResult
    func capture(_ space: FlowSpaceState, layout: Int, trigger: Trigger, date: Date = Date()) -> Bool {
        guard active == space.id else { return false }
        if trigger == .close {
            defer { lastClose = date }
            if let lastClose, date.timeIntervalSince(lastClose) < 60 { return false }
        }
        if trigger == .automatic, let previous = records.checkpoints.first,
           date.timeIntervalSince(previous.date) < 900 { return false }
        guard let point = SpaceCheckpoint(space, layout: layout, date: date, reason: trigger.rawValue) else { return false }
        if let previous = records.checkpoints.first, point.matches(previous) {
            guard trigger == .manual else { return false }
            records.checkpoints.removeFirst()
        }
        records.checkpoints.insert(point, at: 0)
        records.checkpoints = Array(records.checkpoints.prefix(20))
        dirty = true
        return flush()
    }

    @discardableResult
    func flush() -> Bool {
        pending?.cancel()
        pending = nil
        guard dirty else { return true }
        guard let active, let url = file(active) else { return false }
        prune()
        do {
            let data = try JSONEncoder().encode(records)
            guard data.count <= 6_000_000 else { return false }
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true,
                                                    attributes: [.posixPermissions: 0o700])
            try data.write(to: url, options: .atomic)
            dirty = false
            return true
        } catch { return false }
    }

    func clear(space: UUID? = nil) throws {
        if space == nil || space == active {
            pending?.cancel()
            pending = nil
            records = Records()
            lastClose = nil
            dirty = false
        }
        guard let directory else { return }
        let manager = FileManager.default
        if let space {
            if let url = file(space), manager.fileExists(atPath: url.path) { try manager.removeItem(at: url) }
        } else if manager.fileExists(atPath: directory.path) {
            for url in try manager.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
                where url.pathExtension == "json" && UUID(uuidString: url.deletingPathExtension().lastPathComponent) != nil {
                try manager.removeItem(at: url)
            }
        }
    }
}
