import Foundation

struct Emoji: Sendable {
    let symbol: String
    let alias: String
    private let keywords: String

    init(alias: String, symbol: String) {
        self.symbol = symbol
        self.alias = Self.normalize(alias)
        let names = symbol.unicodeScalars.compactMap(\.properties.name)
        keywords = [self.alias, Self.normalize(symbol), Self.normalize(names.joined(separator: " "))]
            .joined(separator: " ")
    }

    // Build one immutable search index off the main thread, shared by subsequent visits.
    static let catalog = Task.detached(priority: .userInitiated) {
        emojiList.map { Emoji(alias: $0.key, symbol: $0.value) }
    }

    static func filter(_ emojis: [Emoji], matching query: String) -> [Emoji] {
        let text = normalize(query)
        guard !text.isEmpty else { return emojis }
        return emojis.filter { $0.keywords.contains(text) }
    }

    private static func normalize(_ text: String) -> String {
        // A pasted emoji can omit the catalog's presentation selector (e.g. ⚽ vs ⚽️).
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: "\u{FE0F}", with: "", options: .literal)
        if text == "-1" { return text } // Thumbs down is a signed alias.
        return text.lowercased()
            .split { $0.isWhitespace || $0 == "_" || $0 == "-" }
            .joined(separator: " ")
    }
}
