import Foundation

/// Only count one completed board per 24 hours, including across restarts.
@MainActor
struct ReviewPolicy {
    private static let day: TimeInterval = 24 * 60 * 60
    private static let requiredCompletions = 3
    private static let cooldown = 180 * day

    private let defaults: UserDefaults
    private let version: String

    init(
        defaults: UserDefaults = .standard,
        version: String = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? ""
    ) {
        self.defaults = defaults
        self.version = version
    }

    func recordCompletion(at now: Date = Date()) -> Bool {
        guard canRequest(at: now) else { return false }
        if let last = defaults.object(forKey: "review.lastCompletion") as? Date,
           now.timeIntervalSince(last) < Self.day { return false }

        let previous = defaults.integer(forKey: "review.completions")
        let count = min(max(0, previous), Self.requiredCompletions - 1) + 1
        defaults.set(count, forKey: "review.completions")
        defaults.set(now, forKey: "review.lastCompletion")
        return count == Self.requiredCompletions
    }

    // StoreKit doesn't tell us whether it displayed a prompt. Limit attempts, even if suppressed.
    func claimRequest(at now: Date = Date()) -> Bool {
        guard defaults.integer(forKey: "review.completions") >= Self.requiredCompletions,
              canRequest(at: now) else { return false }

        defaults.set(version, forKey: "review.lastVersion")
        defaults.set(now, forKey: "review.lastRequest")
        defaults.removeObject(forKey: "review.completions")
        return true
    }

    private func canRequest(at now: Date) -> Bool {
        guard !version.isEmpty, version != defaults.string(forKey: "review.lastVersion") else { return false }
        guard let last = defaults.object(forKey: "review.lastRequest") as? Date else { return true }
        return now.timeIntervalSince(last) >= Self.cooldown
    }
}
