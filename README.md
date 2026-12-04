# VibeGlow ✨

A macOS menu-bar app that turns whatever you're playing in **Spotify** or **Apple Music** into live, animated lyrics on your desktop — plus a glowing screen edge, a lock-screen style clock, and a full-screen "screen saver" mode.

VibeGlow runs as a lightweight overlay: it reads the current track and playback position from your music player with AppleScript, then paints animated lyric styles over your normal desktop without getting in the way (the overlay is click-through except in screen saver mode).

![macOS 13+](https://img.shields.io/badge/macOS-13%2B-blue)

## Requirements

- macOS 13 Ventura or newer
- Xcode Command Line Tools (`xcode-select --install`) — Swift 5.9+
- Spotify or Apple Music, if you want live lyrics (the app also previews with sample lyrics when nothing is playing)

## Build and run

```bash
git clone https://github.com/meghanharsha38-cmyk/VibeGlow.git
cd VibeGlow
swift run -c release
```

Or build a binary and copy it wherever you like:

```bash
swift build -c release
open .build/release/VibeGlow
```

Nothing else to install — VibeGlow has no third-party dependencies and uses SwiftUI/AppKit only.

## Install as a VibeGlow.app

If you'd rather have a double-clickable app than run `swift run` from a terminal, wrap the release build in an app bundle:

```bash
swift build -c release
APP=~/Applications/VibeGlow.app
mkdir -p "$APP/Contents/MacOS"
cp .build/release/VibeGlow "$APP/Contents/MacOS/"
cp -R .build/release/VibeGlow_VibeGlow.bundle "$APP/Contents/MacOS/"

cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key><string>VibeGlow</string>
    <key>CFBundleIdentifier</key><string>com.harsha.vibeglow</string>
    <key>CFBundleName</key><string>VibeGlow</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
</dict>
</plist>
PLIST

open "$APP"
```

`VibeGlow_VibeGlow.bundle` holds the artwork used by the Anime Duet style, so copy it alongside the binary.

The app is **not code-signed or notarized**. macOS will warn that it's from an unidentified developer (or that it can't be verified) the first time you launch it: right-click the app and choose **Open**, or allow it under **System Settings → Privacy & Security → Open Anyway**.

## First launch

macOS will ask for permission to control Spotify and/or Apple Music (Automation permission in **System Settings → Privacy & Security → Automation**). VibeGlow needs that to know which song is playing and where it is in the track; it never sends anything off your Mac.

A ✨ icon appears in the menu bar. The dashboard window opens on launch; close it and reopen it any time from the menu bar icon.

## Features

- **15 lyric styles** across three categories:
  - *Kinetic Type* — Depth Rush, Constellation, Visual 3D Emoji, Ship 3D, Fisheye, Fisheye Emoji, Codestyle, Codestyle Emoji
  - *Motion Scenes* — Branches, Web, Anime Duet
  - *Native Design* — Messages, Money, Map, Notifications
- **Synced lyric overlay** with word-level progress, previous/next line context and per-style animation.
- **Screen Saver Mode** — full-screen lyrics, blurred Ken Burns album art, click-anywhere-to-exit, and its own mini player with artwork dock and transport controls.
- **Screen-edge glow** with curated palettes (Aurora, Velvet Sunset, Cyber Neon, Dream Pastel, …).
- **Desktop clock** overlay in a minimal lock-screen style.
- **Tenglish / Hinglish transliteration** for Latin-script lyric display.
- **Duet voice modes** for two-sided styles such as Anime Duet.
- **Sync offset nudging** (`[` / `]` in the menu) when a player reports its position slightly off.

## Menu bar controls

| Action | Shortcut |
| --- | --- |
| Open dashboard | `D` |
| Toggle screen saver mode | `S` |
| Cycle lyric style | style submenu |
| Cycle duet voice | `V` |
| Tenglish transliteration | `T` |
| Screen edge glow | `G` |
| Lyrics overlay | `L` |
| Desktop clock | `K` |
| Nudge sync −0.2 s / +0.2 s | `[` / `]` |

## How it works

| File | Responsibility |
| --- | --- |
| `Sources/VibeGlowApp.swift` | App entry point, overlay + dashboard windows, menu bar item, event monitors |
| `Sources/Engine.swift` | Playback polling (Spotify / Music via AppleScript), lyric timing clock, glow palettes, settings |
| `Sources/Models.swift` | Lyric styles and their metadata, tracks, palettes |
| `Sources/Styles.swift` | All lyric rendering styles and screen-edge glow drawing |
| `Sources/Resources/` | Anime character art used by the Anime Duet style |

The overlay is a borderless `NSWindow` at `.statusBar` level that joins all Spaces and ignores mouse events, so it never steals focus from what you're doing.

## License

VibeGlow is released under the [MIT License](LICENSE) — you are free to use, modify, fork and redistribute it, including commercially, as long as the copyright notice and license text are kept.
