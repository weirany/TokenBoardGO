import UIKit

final class GoalViewController: UIViewController, UISearchBarDelegate, UICollectionViewDelegate, UICollectionViewDataSource {
    @IBOutlet private weak var searchBar: UISearchBar!
    @IBOutlet private weak var emojiCollection: UICollectionView!

    var onSelectGoal: ((String) -> Void)?
    private var catalog: [Emoji] = []
    private var results: [Emoji] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            title: "Privacy", style: .plain, target: self, action: #selector(showPrivacyPolicy)
        )
        searchBar.delegate = self
        searchBar.autocorrectionType = .no
        searchBar.autocapitalizationType = .none
        searchBar.enablesReturnKeyAutomatically = false
        emojiCollection.delegate = self
        emojiCollection.dataSource = self
        emojiCollection.keyboardDismissMode = .onDrag
        emojiCollection.alwaysBounceVertical = true
        emojiCollection.bottomAnchor.constraint(equalTo: view.keyboardLayoutGuide.topAnchor).isActive = true

        Task { [weak self] in
            let catalog = await Emoji.catalog.value
            self?.catalog = catalog
            self?.updateResults()
        }
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setNavigationBarHidden(false, animated: animated)
    }

    @objc private func showPrivacyPolicy() {
        guard let url = Bundle.main.url(forResource: "PRIVACY", withExtension: "md"),
              let policy = try? String(contentsOf: url, encoding: .utf8) else { return }

        let text = UITextView()
        text.isEditable = false
        text.font = .preferredFont(forTextStyle: .body)
        text.adjustsFontForContentSizeCategory = true
        text.textContainerInset = UIEdgeInsets(top: 16, left: 16, bottom: 24, right: 16)
        // The navigation title replaces the heading in the public Markdown copy.
        text.text = policy.split(separator: "\n", maxSplits: 1).last?
            .trimmingCharacters(in: .whitespacesAndNewlines)
        let controller = UIViewController()
        controller.title = "Privacy Policy"
        controller.view = text
        navigationController?.pushViewController(controller, animated: true)
    }

    private func updateResults() {
        results = Emoji.filter(catalog, matching: searchBar.text ?? "")
        emojiCollection.reloadData()
        emojiCollection.setContentOffset(.zero, animated: false)
        if results.isEmpty && !catalog.isEmpty {
            let label = UILabel()
            label.text = "No goals found"
            label.textColor = .secondaryLabel
            label.textAlignment = .center
            emojiCollection.backgroundView = label
        } else {
            emojiCollection.backgroundView = nil
        }
    }

    func searchBar(_ searchBar: UISearchBar, textDidChange searchText: String) {
        updateResults()
    }

    func searchBarTextDidBeginEditing(_ searchBar: UISearchBar) {
        // Free up a full row of results above the landscape keyboard.
        // iPad doesn't show UISearchBar's cancel button, so keep Back available there.
        guard traitCollection.userInterfaceIdiom == .phone else { return }
        searchBar.setShowsCancelButton(true, animated: true)
        navigationController?.setNavigationBarHidden(true, animated: true)
    }

    func searchBarTextDidEndEditing(_ searchBar: UISearchBar) {
        guard searchBar.showsCancelButton else { return }
        searchBar.setShowsCancelButton(false, animated: true)
        if navigationController?.topViewController === self {
            navigationController?.setNavigationBarHidden(false, animated: true)
        }
    }

    func searchBarSearchButtonClicked(_ searchBar: UISearchBar) {
        searchBar.resignFirstResponder()
    }

    func searchBarCancelButtonClicked(_ searchBar: UISearchBar) {
        searchBar.text = nil
        updateResults()
        searchBar.resignFirstResponder()
    }

    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        results.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        let cell = collectionView.dequeueReusableCell(withReuseIdentifier: "emojiCell", for: indexPath)
        if let cell = cell as? EmojiViewCell, results.indices.contains(indexPath.item) {
            cell.configure(with: results[indexPath.item])
        }
        return cell
    }

    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        guard results.indices.contains(indexPath.item), navigationController?.topViewController === self else { return }
        onSelectGoal?(results[indexPath.item].symbol)
        navigationController?.popViewController(animated: true)
    }
}
