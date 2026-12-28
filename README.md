# Token Board GO

Choose an emoji together and tap a circle each time a step is complete. Five stars show when it’s time for the reward. Token Board GO saves the current board on your device and works offline without ads or an account.

[Get help](SUPPORT.md) · [Privacy policy](PRIVACY.md)

## Building and testing

Open `TokenBoardGO.xcworkspace` in Xcode and select the `TokenBoardGO` scheme.
Version 2.0 uses Swift 6 and runs on iOS 15 or later. Run the tests with
Command-U on an iOS 17 or later simulator. No dependency installation is needed.
The bundled [Smile emoji catalog](TokenBoardGO/Smile/EmojiList.swift) retains
its [MIT license](TokenBoardGO/Smile/Smile-LICENSE.md).

## Rating requests

The app counts at most one completed board every 24 hours. After three
qualifying completions, it waits three seconds on the completed board.
Changing a star, opening the picker, or leaving the app cancels the pending
request. Restoring a finished board never triggers one.

Each StoreKit request is recorded locally, even if iOS shows no dialog.
The app only starts counting again on a different version after at least
180 days. The limits are defined in [ReviewPolicy.swift](TokenBoardGO/ReviewPolicy.swift).

## App Store Link
https://apps.apple.com/us/app/token-board-go/id1180381276
