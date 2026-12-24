# Contributing to ClipVault

Thanks for helping make ClipVault better!

## Getting started
- macOS 13+, Xcode or Command Line Tools (`xcode-select --install`)
- `swift build` to build, `swift test` to run tests, `./build.sh --install` to try the app

## Guidelines
- Keep it native and dependency-free (AppKit/SwiftUI + system frameworks only).
- Keep it light: no polling faster than 0.5s, no network calls, no analytics.
- Privacy first: never record concealed/transient pasteboard items.
- Match the Apple HIG style in `Design.swift` (system colors, SF Symbols).
- Add/extend unit tests in `Tests/` for logic changes.

## Pull requests
1. Fork, branch from `main`, make your change.
2. Run `swift test` and build the app once.
3. Describe what changed and why; screenshots for UI changes are appreciated.
