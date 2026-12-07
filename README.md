# Custom Chess Maker

A native SwiftUI iOS app for creating and playing highly customizable chess variants.

## Current features

- Interactive chessboard with legal destination highlights and alternating White/Black turns.
- King safety: moves that leave your own King in check are rejected.
- Check, checkmate, and stalemate detection for standard boards that contain Kings.
- Custom piece movement: Step, Jump, and Slide, with optional rank-direction mirroring for Black.
- Separate editable movement and capture vectors, with independent capture and empty-square movement toggles.
- Legacy custom pieces without separate capture vectors retain their previous movement behavior.
- Standard pawns move one or two squares on their first move, then one square; captures are diagonal.
- Pawns automatically promote to a Queen on the final rank.
- Undo the previous move, track pieces captured by each side, and view the recent move log.
- Piece appearance editor with eight shapes and eight colors.
- Save, load, create, and delete custom pieces in a local library.
- Spawn selected pieces onto the board during a match.
- Select 6×6, 8×8, 10×10, or 12×12 board sizes.
- Save, load, and delete named board layouts locally.
- Calm, restrained interface inspired by classic Modern UI.

## Technology

- Swift 5.9
- SwiftUI
- iOS 17+
- XcodeGen
- GitHub Actions on macOS

## Build in GitHub

The repository includes a manually triggered **physical-device** workflow:

1. Open the Actions tab.
2. Select **iOS Device Build**.
3. Press **Run workflow**.
4. Open the completed run and download the `custom-chess-iphone-arm64-unsigned-ipa` artifact.

The workflow generates the Xcode project with XcodeGen and builds a Release binary for a physical iPhone (`iphoneos`, `arm64`), not the Simulator. It packages the app as `CustomChess-unsigned.ipa` and uploads it with the build log. The IPA is unsigned: install it only after signing it with a compatible sideloading service such as SideStore. The workflow does not contain an Apple signing certificate or provisioning profile.

The workflow is manual-only and does not run on every push.

## Build locally

```sh
brew install xcodegen
xcodegen generate
xcodebuild -project CustomChess.xcodeproj \
  -scheme CustomChess \
  -configuration Release \
  -sdk iphoneos \
  -destination 'generic/platform=iOS' \
  ARCHS=arm64 CODE_SIGNING_ALLOWED=NO build
```

## Current limitations

This is still an early sandbox, not a finished chess game. It does not yet implement castling, en passant, selectable promotion pieces, or a visual editor for arbitrary drawn shapes. Non-8×8 boards start empty; the standard chess setup is available on 8×8. Board layouts and custom pieces are stored locally on the device.

The GitHub Actions workflow has been added, but a successful Xcode build has not yet been confirmed.
