<div align="center">

<img src="Resources/AppIcon.png" width="120" alt="ClipVault icon">

# ClipVault

**Clipboard history for Mac — simple, native, free.**

Every copy you make — text, images, files, links, colors — kept in your
menu bar and pasted back with one click or your own shortcut, just like
Windows+V. No account, no network, no tracking.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Platform](https://img.shields.io/badge/macOS-13%2B-black.svg)](#requirements)
[![Swift](https://img.shields.io/badge/Swift-5.9-orange.svg)](#build-from-source)
[![Build](https://github.com/yousefmoh2399/mac-clipboard/actions/workflows/build-macos.yml/badge.svg)](https://github.com/yousefmoh2399/mac-clipboard/actions/workflows/build-macos.yml)

![ClipVault](mockup.png)

</div>

> **بالعربي باختصار:** ClipVault أداة مجانية خفيفة للماك تحفظ تاريخ كل ما
> تنسخه. افتحها باختصارك (الافتراضي ⌘⇧V) أو من أيقونة الشريط العلوي،
> واضغط على أي عنصر فيُنسخ ويُلصق فورًا في التطبيق اللي كنت فيه.

## Features

- 📋 **Full history** — text, images (with thumbnails), files, links, hex colors
- 🖱️ **One click = copy + paste** into the app you were using, with a ✓ confirmation
- ⌨️ **Your shortcut** — chosen on first launch (default **⌘⇧V**), changeable anytime
- ⚡ **⌘1–⌘9 quick paste** for the first nine items, ⌘⌫ deletes the selection
- 🔍 Instant search, type filters (All / Text / Images / Files / Links), arrow-key navigation
- 📌 Pin favorites, expanded preview, **Paste as Plain Text**, Copy Only
- ⏸️ Pause recording anywhere with **⌘⇧P**, exclude specific apps by bundle ID
- 🚀 Optional launch at login, menu-bar only (no Dock icon)
- 🪶 **Feather-light** — native Swift (AppKit/SwiftUI), no Electron, no dependencies,
  cached thumbnails, debounced saves; effectively 0% CPU when idle
- 🔒 **Private by design** — everything stays on your Mac. Passwords and
  concealed/transient clipboard items are never recorded. No network, ever
  (the only link is the manual "Check for updates" button)

## Download & install

1. Go to **[Releases](https://github.com/yousefmoh2399/mac-clipboard/releases)** and download
   the latest `ClipVault.dmg` (or `ClipVault-macOS.zip`).
2. Open the DMG and drag **ClipVault** into **Applications**
   (or unzip and move `ClipVault.app` there).
3. First launch: right-click the app → **Open** → **Open** again.
   ClipVault is free and open source but not yet notarized by Apple, so macOS
   asks once. (If you prefer, build it yourself below — same code.)
4. A short welcome screen lets you pick your shortcut, enable launch at
   login, and optionally grant Accessibility for one-click paste.

## Usage

| Action | How |
|---|---|
| Open ClipVault | Your shortcut (default ⌘⇧V) or the menu-bar icon |
| Paste an item | **Click it once** — it copies and pastes immediately |
| Quick paste | ⌘1 … ⌘9 |
| Search / filter | Type, or use the All/Text/Images/Files/Links chips |
| Navigate | ↑ ↓ arrows, Enter to paste, Esc to close |
| More actions | Right-click an item: plain-text paste, copy only, preview, pin, delete |
| Pause recording | ⌘⇧P anywhere, or the pause button in the panel |

**Accessibility permission (optional):** lets ClipVault paste directly into
the previous app. Without it, clicking an item copies it and you press ⌘V.
Grant it in System Settings → Privacy & Security → Accessibility.

## Requirements

macOS 13 (Ventura) or later. Apple Silicon and Intel.

## Build from source

Requires Xcode or the Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/yousefmoh2399/mac-clipboard.git
cd ClipVault
./build.sh --install   # builds ClipVault.app, installs to /Applications, launches
swift test             # unit tests for the history logic
```

## How it works

macOS sends no clipboard-change notification, so ClipVault polls the
pasteboard `changeCount` — a single integer read — on a relaxed timer with
wide tolerance, letting the CPU sleep. History lives in
`~/Library/Application Support/ClipVault/` (JSON index + image files).
See [SECURITY.md](SECURITY.md) for the privacy model.

## Contributing

Issues and pull requests are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md).
Release history is in [CHANGELOG.md](CHANGELOG.md).

## License

[MIT](LICENSE) — free forever.
