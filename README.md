# Custom Chess Maker

A native iOS app for building wildly customizable chess variants.

## Project goals

- Design custom pieces with editable names, shapes, colors, and movement rules.
- Create and save custom piece sets and board presets.
- Spawn pieces onto the board during a live match.
- Play locally with configurable rules.
- Keep the interface calm, simple, and inspired by classic Modern UI: light surfaces, clear typography, restrained accent colors, and no futuristic effects.

## Technology

- Swift
- SwiftUI
- iOS 17+
- XcodeGen project configuration

## Build

Install [XcodeGen](https://github.com/yonaskolb/XcodeGen), then run:

```sh
xcodegen generate
open CustomChess.xcodeproj
```

Select an iOS simulator or device and build the **CustomChess** scheme.

## Current status

Initial app scaffold. The first milestone is the board, piece editor, and in-match spawn workflow. Custom movement rules will be implemented as data-driven rules rather than hard-coded piece types.
