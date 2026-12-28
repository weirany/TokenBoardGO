import UIKit
import XCTest
@testable import TokenBoardGO

@MainActor
final class TokenBoardGOTests: XCTestCase {
    private let day: TimeInterval = 86_400
    private let start = Date(timeIntervalSince1970: 1_700_000_000)

    private func makeDefaults() throws -> UserDefaults {
        let suite = "TokenBoardGOTests.\(UUID().uuidString)"
        addTeardownBlock {
            UserDefaults(suiteName: suite)?.removePersistentDomain(forName: suite)
        }
        return try XCTUnwrap(UserDefaults(suiteName: suite))
    }

    func testFreshBoardAndCompletion() throws {
        let defaults = try makeDefaults()
        var board = TokenBoard(defaults: defaults)
        XCTAssertEqual(board.goal, "❓")
        XCTAssertEqual(board.stars, Array(repeating: false, count: 5))
        for index in [3, 1, 4, 0, 2] {
            XCTAssertFalse(board.isComplete)
            board.toggleStar(at: index)
        }
        XCTAssertTrue(TokenBoard(defaults: defaults).isComplete)
        board.toggleStar(at: 1)
        XCTAssertFalse(board.isComplete)
        XCTAssertEqual(TokenBoard(defaults: defaults).stars, [true, false, true, true, true])
    }

    func testVersionOneBoardSurvivesUpgradeAndGoalChanges() throws {
        let defaults = try makeDefaults()
        let stars = [true, false, true, true, false]
        defaults.set(stars, forKey: "starsStatus")
        defaults.set("🍕", forKey: "goal")
        var board = TokenBoard(defaults: defaults)
        XCTAssertEqual(board.goal, "🍕")
        XCTAssertEqual(board.stars, stars)
        board.goal = "👩‍👩‍👧‍👦"
        let restored = TokenBoard(defaults: defaults)
        XCTAssertEqual(restored.goal, "👩‍👩‍👧‍👦")
        XCTAssertEqual(restored.stars, stars)
    }

    func testInvalidDataAndOutOfBoundsTapsAreSafe() throws {
        let defaults = try makeDefaults()
        for invalid in [[true], [true, false, true, false, true, true], ["bad", "data", "", "", ""]] as [Any] {
            defaults.set(invalid, forKey: "starsStatus")
            var board = TokenBoard(defaults: defaults)
            board.toggleStar(at: -1)
            board.toggleStar(at: 5)
            XCTAssertEqual(board.stars, Array(repeating: false, count: 5))
            board.toggleStar(at: 0)
            XCTAssertTrue(TokenBoard(defaults: defaults).stars[0])
        }
        for invalid in ["", " ", "invalid", 1] as [Any] {
            defaults.set(invalid, forKey: "goal")
            XCTAssertEqual(TokenBoard(defaults: defaults).goal, "❓")
        }
    }

    func testRapidCompletionsAndRestartsCountOnlyOncePerDay() throws {
        let defaults = try makeDefaults()
        let policy = ReviewPolicy(defaults: defaults, version: "2.0")
        XCTAssertFalse(policy.claimRequest(at: start))
        XCTAssertFalse(policy.recordCompletion(at: start))
        for offset in 1...100 {
            let restarted = ReviewPolicy(defaults: defaults, version: "2.0")
            XCTAssertFalse(restarted.recordCompletion(at: start + Double(offset)))
        }
        XCTAssertFalse(policy.recordCompletion(at: start - day))
        XCTAssertFalse(policy.recordCompletion(at: start + day - 1))
        XCTAssertFalse(policy.recordCompletion(at: start + day))
        XCTAssertFalse(policy.claimRequest(at: start + day))
        XCTAssertTrue(policy.recordCompletion(at: start + 2 * day))
        XCTAssertTrue(policy.claimRequest(at: start + 2 * day + 3))
        XCTAssertFalse(policy.claimRequest(at: start + 2 * day + 4))
    }

    func testReviewRequiresNewVersionAndLongCooldownEvenAfterRelaunch() throws {
        let defaults = try makeDefaults()
        let first = ReviewPolicy(defaults: defaults, version: "2.0")
        for offset in 0...2 {
            _ = first.recordCompletion(at: start + Double(offset) * day)
        }
        let request = start + 2 * day
        XCTAssertTrue(first.claimRequest(at: request))
        let same = ReviewPolicy(defaults: defaults, version: "2.0")
        for offset in 365...370 {
            XCTAssertFalse(same.recordCompletion(at: request + Double(offset) * day))
        }
        XCTAssertFalse(same.claimRequest(at: request + 371 * day))

        let update = ReviewPolicy(defaults: defaults, version: "2.1")
        for offset in 1...179 {
            XCTAssertFalse(update.recordCompletion(at: request + Double(offset) * day))
        }
        XCTAssertFalse(update.recordCompletion(at: request + 180 * day - 1))
        XCTAssertFalse(update.recordCompletion(at: request + 180 * day))
        XCTAssertFalse(update.recordCompletion(at: request + 181 * day))
        XCTAssertTrue(update.recordCompletion(at: request + 182 * day))
        XCTAssertTrue(update.claimRequest(at: request + 182 * day))
    }

    func testInterruptedReviewWaitsForAnotherDayWithoutLoggingAnAttempt() throws {
        let defaults = try makeDefaults()
        let policy = ReviewPolicy(defaults: defaults, version: "2.0")
        XCTAssertFalse(policy.recordCompletion(at: start))
        XCTAssertFalse(policy.recordCompletion(at: start + day))
        XCTAssertTrue(policy.recordCompletion(at: start + 2 * day))
        // The app left the board before it could ask StoreKit.
        let restarted = ReviewPolicy(defaults: defaults, version: "2.0")
        XCTAssertFalse(restarted.recordCompletion(at: start + 2 * day + 60))
        XCTAssertTrue(restarted.recordCompletion(at: start + 3 * day))
        XCTAssertTrue(restarted.claimRequest(at: start + 3 * day))
    }

    func testMissingAppVersionNeverRequestsAReview() throws {
        let policy = ReviewPolicy(defaults: try makeDefaults(), version: "")
        for offset in 0...4 {
            XCTAssertFalse(policy.recordCompletion(at: start + Double(offset) * day))
        }
        XCTAssertFalse(policy.claimRequest(at: start + 5 * day))
    }

    func testCatalogContainsEveryGoalInStableOrder() async {
        let catalog = await Emoji.catalog.value
        XCTAssertEqual(catalog.count, 1491)
        XCTAssertEqual(catalog.map(\.symbol), emojiList.map(\.value))
        XCTAssertEqual(Set(catalog.map(\.symbol)).count, catalog.count)
        XCTAssertTrue(catalog.allSatisfy { $0.symbol.count == 1 && !$0.alias.isEmpty })
    }

    func testFamilyGoalChoices() async {
        let catalog = await Emoji.catalog.value
        XCTAssertEqual(Emoji.filter(catalog, matching: "puzzle").map(\.symbol), ["🧩"])
        XCTAssertEqual(Emoji.filter(catalog, matching: "bubbles").map(\.symbol), ["🫧"])
        let excluded = Set(["🖕", "🚬", "🍺", "🍷", "🔫", "💣", "🗡", "⚔️", "🔪", "🎰"])
        XCTAssertTrue(excluded.isDisjoint(with: catalog.map(\.symbol)))
    }

    func testPrivacyPolicyIsAvailableOffline() throws {
        let url = try XCTUnwrap(Bundle.main.url(forResource: "PRIVACY", withExtension: "md"))
        let policy = try String(contentsOf: url, encoding: .utf8)
        XCTAssertTrue(policy.contains("Token Board GO Privacy Policy"))
        XCTAssertTrue(policy.contains("delete the app"))
    }

    func testSearchByAliasUnicodeNameAndSymbol() async {
        let catalog = await Emoji.catalog.value
        func matches(_ text: String) -> [String] {
            Emoji.filter(catalog, matching: text).map(\.symbol)
        }
        XCTAssertEqual(matches("  \n  ").count, catalog.count)
        XCTAssertEqual(matches("  PiZzA "), ["🍕"])
        XCTAssertEqual(matches("🍕"), ["🍕"])
        XCTAssertEqual(matches("⚽"), ["⚽️"])
        XCTAssertEqual(matches("-1"), ["👎"])
        XCTAssertTrue(matches("slice of pizza").contains("🍕"))
        XCTAssertTrue(matches("ice   cream").contains("🍨"))
        XCTAssertEqual(matches("ice_cream"), matches("ice-cream"))
        XCTAssertTrue(matches("definitely-no-such-alias").isEmpty)
    }

    func testPickerKeepsEarlySearchAndReturnsTheSelectedGoal() async throws {
        let scene = try XCTUnwrap(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        let window = try XCTUnwrap((scene.delegate as? SceneDelegate)?.window)
        let navigation = try XCTUnwrap(window.rootViewController as? UINavigationController)
        let board = try XCTUnwrap(navigation.topViewController as? MainViewController)
        defer { navigation.popToRootViewController(animated: false) }
        let goal = try XCTUnwrap(board.view.subviews.first { $0.accessibilityIdentifier == "goal" } as? UIButton)
        goal.sendActions(for: .touchUpInside)
        let picker = try XCTUnwrap(navigation.topViewController as? GoalViewController)
        XCTAssertNotNil(picker.onSelectGoal)
        var selected: String?
        picker.onSelectGoal = { selected = $0 }

        let search = try XCTUnwrap(picker.view.subviews.compactMap { $0 as? UISearchBar }.first)
        let grid = try XCTUnwrap(picker.view.subviews.compactMap { $0 as? UICollectionView }.first)
        // Type before the catalog task can update the UI.
        search.text = "pizza"
        picker.searchBar(search, textDidChange: "pizza")
        // UIKit can defer a pop requested during the push transition on older OS versions.
        for _ in 0..<300 {
            if grid.numberOfItems(inSection: 0) > 0 && navigation.transitionCoordinator == nil { break }
            try await Task.sleep(nanoseconds: 10_000_000)
        }
        XCTAssertNil(navigation.transitionCoordinator)
        XCTAssertEqual(grid.numberOfItems(inSection: 0), 1)
        grid.layoutIfNeeded()
        let result = try XCTUnwrap(grid.cellForItem(at: IndexPath(item: 0, section: 0)))
        XCTAssertEqual(result.accessibilityLabel, "pizza")
        search.text = "no result here"
        picker.searchBar(search, textDidChange: "no result here")
        XCTAssertEqual(grid.numberOfItems(inSection: 0), 0)
        XCTAssertNotNil(grid.backgroundView)
        picker.collectionView(grid, didSelectItemAt: IndexPath(item: 0, section: 0))
        XCTAssertNil(selected)

        picker.searchBarCancelButtonClicked(search)
        XCTAssertEqual(grid.numberOfItems(inSection: 0), emojiList.count)
        XCTAssertNil(grid.backgroundView)
        search.text = "pizza"
        picker.searchBar(search, textDidChange: "pizza")
        picker.collectionView(grid, didSelectItemAt: IndexPath(item: 0, section: 0))
        XCTAssertEqual(selected, "🍕")
        for _ in 0..<300 {
            if navigation.topViewController === board && navigation.transitionCoordinator == nil { break }
            try await Task.sleep(nanoseconds: 10_000_000)
        }
        XCTAssertIdentical(navigation.topViewController, board)
    }
}
