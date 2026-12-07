# Custom Chess Maker

A native SwiftUI iOS app for creating and playing highly customizable chess variants.

## Project goals

- Create custom pieces with editable names and symbols.
- Define movement using editable file/rank vectors.
- Choose whether a piece slides, steps, or jumps.
- Configure capturing and movement to empty squares independently.
- Save custom pieces locally in the piece library.
- Spawn selected pieces onto the board during a match.
- Highlight legal destinations and stop sliding movement at blockers.
- Keep the interface calm and simple, inspired by classic Modern UI.

## Technology

- Swift 5.9
- SwiftUI
- iOS 17+
- XcodeGen
- GitHub Actions on macOS

## Build in GitHub

The repository includes a manually triggered workflow:

1. Open the Actions tab.
2. Select iOS Build.
3. Press Run workflow.
4. Open the completed run and download the custom-chess-ios-build artifact.

The workflow generates the Xcode project with XcodeGen and compiles the app for the iOS Simulator without code signing. It also uploads the build log. This produces a simulator app, not a device-installable IPA.

## Build locally

```sh

brew install xcodegen
xcodegen generate
xcodebuild -project CustomChess.xcodeproj \\
  -scheme CustomChess \\
  -sdk iphonesimulator \\
  -destination 'generic/platform=iOS Simulator' \\
  CODE_SIGNING_ALLOWED=NO build

```

## Current implementation

- 8×8 interactive board with selection and legal-move highlights.
- Step, jump, and sliding movement vectors.
- Sliding pieces stop when they reach another piece.
- Capture and empty-square movement toggles.
- Editable piece names, symbols, movement vectors, and presets.
- Local persistence for the custom piece library.
- In-match spawning with selectable side.
- Clear and reset board controls.

## Known limitations

This is an early playable foundation, not yet a complete chess rules engine. It does not currently implement turns, check/checkmate, castling, en passant, promotion, custom board dimensions, or a visual shape editor. The starter board is a sandbox for testing piece movement; its pawn behavior is not yet the full standard chess pawn rule set.

The GitHub workflow is manual-only. It will not start on every push.
