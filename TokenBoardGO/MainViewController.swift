import StoreKit
import UIKit

final class MainViewController: UIViewController {
    @IBOutlet private weak var goalButton: UIButton!
    @IBOutlet private weak var starStack: UIStackView!

    private var board = TokenBoard()
    private let reviews = ReviewPolicy()
    private var pendingReview: Task<Void, Never>?

    override func viewDidLoad() {
        super.viewDidLoad()
        goalButton.titleLabel?.adjustsFontSizeToFitWidth = true
        goalButton.titleLabel?.lineBreakMode = .byClipping
        goalButton.accessibilityLabel = "Choose a goal"
        goalButton.accessibilityIdentifier = "goal"

        for (index, view) in starStack.arrangedSubviews.enumerated() {
            guard let button = view as? UIButton, board.stars.indices.contains(index) else { continue }
            button.titleLabel?.adjustsFontSizeToFitWidth = true
            button.accessibilityIdentifier = "star-\(index + 1)"
            button.accessibilityLabel = "Star \(index + 1) of \(board.stars.count)"
            updateStar(button, at: index)
        }

        NotificationCenter.default.addObserver(
            self, selector: #selector(sceneWillDeactivate(_:)),
            name: UIScene.willDeactivateNotification, object: nil
        )
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(true, animated: animated)
        let goal = board.goal
        goalButton.setTitle(goal, for: .normal)
        goalButton.accessibilityValue = goal
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        cancelReview()
    }

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        if let picker = segue.destination as? GoalViewController {
            picker.onSelectGoal = { [weak self] goal in
                self?.board.goal = goal
            }
        }
    }

    @IBAction private func starClicked(_ sender: UIButton) {
        guard let index = starStack.arrangedSubviews.firstIndex(of: sender),
              board.stars.indices.contains(index) else { return }

        cancelReview()
        board.toggleStar(at: index)
        updateStar(sender, at: index)
        if board.isComplete && reviews.recordCompletion() {
            scheduleReview()
        }
    }

    private func updateStar(_ button: UIButton, at index: Int) {
        let earned = board.stars[index]
        button.setTitle(earned ? "🌟" : "⚪️", for: .normal)
        button.accessibilityValue = earned ? "Earned" : "Empty"
    }

    @objc private func sceneWillDeactivate(_ notification: Notification) {
        if let scene = notification.object as? UIWindowScene, scene === viewIfLoaded?.window?.windowScene {
            cancelReview()
        }
    }

    private func cancelReview() {
        pendingReview?.cancel()
        pendingReview = nil
    }

    private func scheduleReview() {
        // Give the family a chance to move on before asking on an idle, completed board.
        pendingReview = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 3_000_000_000)
            guard !Task.isCancelled, let self, self.board.isComplete,
                  self.navigationController?.visibleViewController === self,
                  let window = self.viewIfLoaded?.window, window.isKeyWindow,
                  let scene = window.windowScene, scene.activationState == .foregroundActive,
                  self.reviews.claimRequest() else { return }

            if #available(iOS 16.0, *) {
                AppStore.requestReview(in: scene)
            } else {
                SKStoreReviewController.requestReview(in: scene)
            }
        }
    }
}
