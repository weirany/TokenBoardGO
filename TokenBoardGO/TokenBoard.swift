import Foundation

struct TokenBoard {
    static let starCount = 5
    private let defaults: UserDefaults
    private(set) var stars: [Bool]

    // Keep the original keys and value types so upgrades retain the current board.
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let saved = defaults.array(forKey: "starsStatus") as? [Bool], saved.count == Self.starCount {
            stars = saved
        } else {
            stars = Array(repeating: false, count: Self.starCount)
        }
    }

    var goal: String {
        get {
            guard let saved = defaults.object(forKey: "goal") as? String,
                  saved.count == 1, !saved.allSatisfy(\.isWhitespace) else { return "❓" }
            return saved
        }
        set { defaults.set(newValue, forKey: "goal") }
    }

    var isComplete: Bool { !stars.contains(false) }

    mutating func toggleStar(at index: Int) {
        guard stars.indices.contains(index) else { return }
        stars[index].toggle()
        defaults.set(stars, forKey: "starsStatus")
    }
}
