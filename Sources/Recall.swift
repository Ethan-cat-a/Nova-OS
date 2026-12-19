import Foundation

/// A local query over existing history metadata. No separate visit or page index.
struct Recall {
    enum Kind { case pages, searches }
    private var kind: Kind?
    private var period: Range<Date>?
    private var terms: [String] = []

    private static func words(_ text: String) -> [String] {
        text.folding(options: [.diacriticInsensitive, .caseInsensitive], locale: Locale(identifier: "en_US_POSIX"))
            .split { !$0.isLetter && !$0.isNumber }.map(String.init)
    }

    static func recognizes(_ text: String) -> Bool {
        let query = text.lowercased()
        return query == "recall" || ["recall ", "recall:", "find that ", "find the page ", "what did i search ", "what did i read "].contains(where: query.hasPrefix)
    }

    init(_ input: String, now: Date = Date(), calendar: Calendar = .current) {
        var words = Self.words(String(input.prefix(500)))
        if words.first == "recall" { words.removeFirst() }
        let today = calendar.startOfDay(for: now)
        func day(_ index: Int) -> Date {
            calendar.date(byAdding: .day, value: index, to: today) ?? today
        }
        let weekdays = ["sunday","monday","tuesday","wednesday","thursday","friday","saturday"]
        if let index = words.firstIndex(of: "yesterday") {
            period = day(-1)..<today
            words.remove(at: index)
        } else if let index = words.firstIndex(of: "today") {
            period = today..<day(1)
            words.remove(at: index)
        } else if let index = words.firstIndex(of: "last"), index + 1 < words.count {
            let name = words[index + 1]
            if let weekday = weekdays.firstIndex(of: name) {
                let delta = (calendar.component(.weekday, from: today) - 1 - weekday + 7) % 7
                let offset = delta == 0 ? -7 : -delta
                period = day(offset)..<day(offset + 1)
            } else if name == "week", let start = calendar.dateInterval(of: .weekOfYear, for: today)?.start,
                      let previous = calendar.date(byAdding: .weekOfYear, value: -1, to: start) {
                period = previous..<start
            }
            if period != nil { words.removeSubrange(index...index+1) }
        }
        if words.contains("searches") || words.contains("searched") || words.starts(with: ["what","did","i","search"]) {
            kind = .searches
        } else if words.contains("pages") || words.contains("visited") || words.contains("read") {
            kind = .pages
        }
        let filler: Set<String> = ["find","that","the","a","an","i","me","my","about","from","on","what","did","for","show","article","page","pages","read","visited","searches","searched"]
        if words.starts(with: ["what","did","i","search"]) { words.removeFirst(4) }
        terms = words.filter { !filler.contains($0) }
    }

    func score(title: String, value: String, search: Bool, date: Date) -> Int? {
        if let period, !period.contains(date) { return nil }
        if let kind, (kind == .searches) != search { return nil }
        if terms.isEmpty { return 0 }
        let heading = Self.words(title).joined(separator: " ")
        let location = Self.words(value.removingPercentEncoding ?? value).joined(separator: " ")
        var score = 0
        for term in terms {
            if heading.contains(term) { score += 3 }
            else if location.contains(term) { score += 1 }
            else { return nil }
        }
        return score
    }
}
