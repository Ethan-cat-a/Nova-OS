import Foundation

struct SiteLogin: Equatable {
    let origin: String
    let username: String
    let password: String

    static func origin(_ url: URL) -> String? {
        guard url.scheme?.lowercased() == "https", url.user == nil, url.password == nil,
              let host = url.host?.lowercased(), !host.isEmpty, !host.contains("%"),
              !host.contains("\\"), !host.contains(where: { !$0.isASCII }),
              (1...65535).contains(url.port ?? 443) else { return nil }
        let port = url.port ?? 443
        return "https://" + host + (port == 443 ? "" : ":\(port)")
    }
}

enum BrowserImport {
    enum Failure: Error { case invalid, tooLarge }
    struct Batch<T> {
        var entries: [T] = []
        var skipped = 0
    }

    static func read(_ file: URL) throws -> String {
        let handle = try FileHandle(forReadingFrom: file)
        defer { try? handle.close() }
        let limit = 8 * 1024 * 1024
        guard let data = try handle.read(upToCount: limit + 1), data.count <= limit else { throw Failure.tooLarge }
        guard let text = String(data: data, encoding: .utf8), !text.contains("\0") else { throw Failure.invalid }
        return text
    }

    static func bookmarks(_ html: String, existing: Set<String>) throws -> Batch<(String,String)> {
        guard !html.localizedCaseInsensitiveContains("<!ENTITY") else { throw Failure.invalid }
        let doc = try XMLDocument(data: Data(html.utf8), options: [.documentTidyHTML, .nodeLoadExternalEntitiesNever])
        var seen = existing
        var batch = Batch<(String,String)>()
        for case let link as XMLElement in try doc.nodes(forXPath: "//a[@href]") {
            guard let raw = link.attribute(forName: "href")?.stringValue,
                  let url = URL(string: raw), ["http","https"].contains(url.scheme?.lowercased() ?? ""),
                  url.host?.isEmpty == false, url.user == nil, url.password == nil,
                  seen.insert(url.absoluteString).inserted else { batch.skipped += 1; continue }
            let title = link.stringValue?.split(whereSeparator: { $0.isWhitespace }).joined(separator: " ") ?? ""
            batch.entries.append((String((title.isEmpty ? raw : title).prefix(200)), url.absoluteString))
        }
        return batch
    }

    static func logins(_ text: String) throws -> Batch<SiteLogin> {
        var batch = Batch<SiteLogin>()
        var seen = Set<[String]>()
        var indices: (Int,Int,Int)?
        var row = [String](), field = ""
        var quoted = false, closed = false
        func endField() throws {
            guard row.count < 128 else { throw Failure.invalid }
            row.append(field)
            field = ""
            closed = false
        }
        func endRow() throws {
            try endField()
            defer { row.removeAll(keepingCapacity: true) }
            if row.allSatisfy({ $0.isEmpty }) { return }
            guard let (u,n,p) = indices else {
                let headers = row.map { $0.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
                guard let u = headers.firstIndex(where: { ["url","website","login_uri","login url"].contains($0) }),
                      let n = headers.firstIndex(where: { ["username","login_username","login username"].contains($0) }),
                      let p = headers.firstIndex(where: { ["password","login_password","login password"].contains($0) })
                else { throw Failure.invalid }
                indices = (u,n,p)
                return
            }
            guard row.count > max(u,n,p), let url = URL(string: row[u]),
                  let origin = SiteLogin.origin(url), !row[n].isEmpty, !row[p].isEmpty,
                  row[n].utf8.count <= 512, row[p].utf8.count <= 4096,
                  !row[n].unicodeScalars.contains(where: CharacterSet.controlCharacters.contains),
                  seen.insert([origin,row[n]]).inserted else { batch.skipped += 1; return }
            batch.entries.append(SiteLogin(origin: origin, username: row[n], password: row[p]))
        }
        for ch in text.dropFirst(text.first == "\u{feff}" ? 1 : 0) {
            if quoted {
                if ch == "\"" { quoted = false; closed = true }
                else { field.append(ch) }
            } else if ch == "\"" {
                if closed { field.append(ch) }
                else if !field.isEmpty { throw Failure.invalid }
                quoted = true
                closed = false
            } else if ch == "," { try endField() }
            else if ch == "\n" || ch == "\r" || ch == "\r\n" { try endRow() }
            else if closed { throw Failure.invalid }
            else { field.append(ch) }
        }
        guard !quoted else { throw Failure.invalid }
        try endRow()
        guard indices != nil else { throw Failure.invalid }
        return batch
    }
}
