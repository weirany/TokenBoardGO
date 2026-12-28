import UIKit

final class EmojiViewCell: UICollectionViewCell {
    @IBOutlet private weak var emojiLabel: UILabel!

    func configure(with emoji: Emoji) {
        emojiLabel.text = emoji.symbol
        isAccessibilityElement = true
        accessibilityTraits = .button
        accessibilityLabel = emoji.alias
        accessibilityIdentifier = "emoji-\(emoji.symbol)"
    }
}
