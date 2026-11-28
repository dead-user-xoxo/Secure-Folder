# Credits

## App
- **Secure Folder** by the Secure Folder contributors, released under the MIT License (see `LICENSE.txt`).

## Built with (Apple, part of macOS / Xcode Command Line Tools)
- Swift, SwiftUI and AppKit
- `hdiutil`: creates, opens, changes the password of and ejects the encrypted disk images
- `ditto`: copies files while keeping their metadata
- `codesign`, `lipo`, `iconutil`: used only by the build script

These are tools built into macOS. Secure Folder calls them; it does not include or redistribute any of their code.

## Build tools (not part of the app)
- **dmgbuild** (MIT License) makes the styled installer window in the DMG. It is only used when building and is not included in the app.

## Icon
- The app icon (a black folder with a silver padlock) was drawn from scratch in code for this project (`Source code/make-icon.swift`).
- It uses no stock art, fonts, logos or third-party images, and is covered by the same MIT License.

## README badges
- The badges in the GitHub README are images loaded from shields.io. They are not part of the app.

## Third-party code
- None inside the app. Secure Folder has no third-party libraries or packages. The DMG installer window is made with dmgbuild at build time.
- The DMG background was drawn in code for this project (`Source code/make-dmg-background.swift`).
