<div align="center">

<img src="docs/logo.png" alt="LyricFlow logo" width="128" height="128" />

# LyricFlow

English | [简体中文](README.zh-CN.md)

</div>

Desktop lyrics for macOS. LyricFlow follows the music app you are playing and shows synced lyrics and a live spectrum on the desktop.

It supports NetEase Cloud Music, QQ Music, Spotify, and Apple Music. The app runs from the menu bar. The lyric window can be locked and click through the mouse.

<p align="center">
  <img src="docs/desktop.png" alt="LyricFlow settings and preview" width="720" />
</p>

## Features

- Show synced lyrics by playback position, with dual lines, translations, and word-by-word highlighting
- Prefer word-timed lyrics; if none are available, estimate timing from each line
- Lyric animations: line flow, beat breath, static, word bounce, wave, and chase light
- Line transitions: smooth scroll, crossfade, slide, page turn, and 14 effects in total, with adjustable speed or instant switching
- Live spectrum styles: light curtain, origami, bars, mountains, matrix, strings, and flame feathers, either beside the lyrics or pinned above the Dock
- Detect the active player automatically, or follow one client only
- Online lyrics, local LRC import, and lyric cache
- Menu bar performance monitor

## Requirements

- Apple Silicon Mac
- macOS 15 or later
- The macOS client for NetEase Cloud Music, QQ Music, Spotify, or Apple Music

The current release build targets Apple Silicon. Lyric sync depends on the player providing the track title and playback position to macOS.

## Install

1. Open `LyricFlow.dmg`
2. Drag `LyricFlow` into Applications
3. Open LyricFlow from Applications

This is a locally signed app and is not notarized by Apple. If macOS says the developer cannot be verified, right-click LyricFlow in Applications and choose Open.

After launch, look at the menu bar in the top-right corner. Click the LyricFlow icon to open settings.

## Usage

1. Open a supported music app and play a song. LyricFlow shows desktop lyrics automatically, and waits when nothing is playing.
2. In the top-right of settings, choose Auto Detect, or follow one client. Auto mode ignores browser playback.
3. Turn on Online Lyrics, or import a timestamped UTF-8 LRC file for the current song.
4. For the spectrum, turn on Live Audio and allow the system recording permission when prompted. LyricFlow analyzes only the current player audio. It does not write audio to disk or use the microphone.
5. Lyrics are locked and click-through by default. Move the pointer over the lyrics and click the lock icon to unlock and drag them.

Settings are saved automatically. Left-click the menu bar icon to open settings. Right-click, or Control-click, to view the performance monitor or quit the app.

### Lyric sources

When online lyrics are enabled, LyricFlow searches by title and artist in this order:

1. NetEase Cloud Music word-timed lyrics
2. AMLL TTML
3. Kugou KRC
4. QQ Music QRC
5. Line-timed lyrics or LRCLIB

Imported LRC files take priority over the online cache. Local files are stored in:

`~/Library/Application Support/LyricFlow/Lyrics/`

- `.local.lrc`: manually imported
- `.cache.lrc`: online cache

Turning off online lookup does not delete the cache.

### Display and sync

- A positive Offset value shows lyrics earlier; a negative value delays them
- When a translation shares the same timestamp, the second line prefers the translation
- If word timing is missing, the current line duration is divided evenly across characters
- The settings preview uses sample data; desktop lyrics show only real playback
- The spectrum can sit inside the lyric window or stay pinned above the Dock, with width adjustable from 20% to 100%

## Permissions

The live spectrum needs Screen & System Audio Recording permission. If it was denied earlier, open **System Settings → Privacy & Security → Screen & System Audio Recording**, enable LyricFlow, then quit and reopen the app.

Changing the app path or re-signing it may require granting permission again.

## Build from source

You need Flutter 3.50.1, Dart 3.14, and Xcode. The first build downloads and verifies media-control. It is not installed globally.

```sh
make run      # Start a development build; press r to hot reload, q to quit
make start    # Open the last release build, building it first if needed
make build    # Build the release app and create LyricFlow.dmg
make package  # Same as make build
make check    # Static analysis and tests
```

`make build` produces:

- App: `build/macos/Build/Products/Release/LyricFlow.app`
- Disk image: `LyricFlow.dmg` in the project root

To use a custom Xcode path:

```sh
make build DEVELOPER_DIR=/path/to/Xcode.app/Contents/Developer
```

Additional checks:

```sh
dart tool/check_lyrics.dart
swiftc macos/Runner/{Spectrum,Playback}.swift tool/CheckSpectrum.swift -o build/check-spectrum
build/check-spectrum
```

The online lyric check requests only a fixed test track. The spectrum check uses generated sine waves and silence only.

## Limitations

- LyricFlow uses the bundled media-control 0.9.1 / MediaRemoteAdapter to read system media info, through the private MediaRemote interface. Sync may fail after a system update or when a player does not publish media info.
- It does not use Accessibility, screenshots, or client injection.
- Online lyric APIs are not guaranteed to stay stable or cover every song.
- When both windows are hidden, media listening and audio capture pause.

## Third-party components

media-control and MediaRemoteAdapter are licensed under BSD 3-Clause. See [`tool/Media-LICENSE.txt`](tool/Media-LICENSE.txt).

## License

LyricFlow is licensed under the [Apache License 2.0](LICENSE).
