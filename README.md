<div align="center">

<img src="docs/logo.png" alt="LyricFlow logo" width="128" height="128" />

# LyricFlow

English | [简体中文](README.zh-CN.md)

</div>

Desktop lyrics for macOS. LyricFlow follows the music app you are playing and shows synced lyrics and a live spectrum on the desktop.

It supports NetEase Cloud Music, QQ Music, Spotify, and Apple Music. The app runs from the menu bar. You can lock the lyrics in place.

<p align="center">
  <img src="docs/desktop_en.png" alt="LyricFlow settings and preview" width="720" />
</p>

## Features

- Show synced lyrics by playback position, with dual lines, translations, and word-by-word highlighting
- Prefer word-timed lyrics; if none are available, estimate timing from each line
- Lyric animations: line flow, beat breath, static, word bounce, wave, and chase light
- Line transitions: smooth scroll, crossfade, slide, page turn, and 14 effects in total, with adjustable speed or instant switching
- Live spectrum styles: light curtain, origami, bars, mountains, matrix, strings, and flame feathers, either beside the lyrics or pinned above the Dock
- Detect the active player automatically, or follow one client only
- Automatic online lyric matching and caching
- Menu bar performance monitor

## Requirements

- Apple Silicon Mac
- macOS 15 or later
- The macOS client for NetEase Cloud Music, QQ Music, Spotify, or Apple Music

The current release build targets Apple Silicon. Lyric sync depends on the player providing the track title and playback position to macOS.

## Install

1. If LyricFlow is running, right-click its menu bar icon and choose Quit.
2. Double-click `LyricFlow.pkg` and follow the macOS Installer prompts.
3. Open LyricFlow from Applications. Both installs and upgrades target `/Applications/LyricFlow.app`.

Optionally enable **Launch with music apps**. macOS registers LyricFlow Music Launcher as a login item. This helper listens for app launches and opens LyricFlow in the background when NetEase Cloud Music, QQ Music, Spotify or Apple Music starts. Quitting LyricFlow leaves this preference active. Turn it off to remove the login item.

This build is for local testing. The app uses an ad hoc signature. The installer has no Developer ID Installer signature or Apple notarization.

After launch, look at the menu bar in the top-right corner. Click the LyricFlow icon to open settings.

## Usage

LyricFlow follows the first supported macOS language preference and falls back to English. It supports Simplified and Traditional Chinese, English, Japanese, Korean, Spanish, French, German, Brazilian Portuguese, Italian and Russian. Use the language dropdown in settings to override this or restore Follow system. The choice is saved automatically and does not change song lyrics or translations.

1. Open a supported music app and play a song. LyricFlow shows desktop lyrics automatically, and waits when nothing is playing.
2. In the top-right of settings, choose Auto Detect, or follow one client. Auto mode ignores browser playback.
3. The footer shows the cover, title, artist and progress. Use the controls above the timeline to skip tracks or toggle playback. Click the cover to retry lyric matching.
4. For the spectrum, turn on Live Audio and allow the system recording permission when prompted. LyricFlow analyzes only the current player audio. It does not write audio to disk or use the microphone.
5. Lyrics hide when playback stops or pauses and reappear on resume. While locked, only the central 80 × 28 pt area of the main lyric line captures clicks. Hold there for 0.8 seconds to unlock, then release and drag. Click the lock control to lock again.

Settings are saved automatically. Left-click the menu bar icon to open settings. Right-click, or Control-click, to view the performance monitor or quit the app.

### Lyric sources

LyricFlow automatically searches these providers by song title and artist in order.

1. QQ Music QRC
2. Kugou KRC
3. NetEase Cloud Music word-timed lyrics
4. AMLL TTML
5. LRCLIB

Previously imported LRC files take priority over the online cache. Local files are stored in:

`~/Library/Application Support/LyricFlow/Lyrics/`

- `.local.lrc`: manually imported
- `.cache.lrc`: online cache

Previously imported files remain available.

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
make build    # Build the release app and create LyricFlow.pkg
make package  # Same as make build
make check    # Static analysis and tests
```

`make build` produces:

- App: `build/macos/Build/Products/Release/LyricFlow.app`
- Installer package: `LyricFlow.pkg` in the project root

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

## Automatic releases

After a pull request merges into `main`, [GitHub Actions](.github/workflows/release.yml) checks the merge commit, runs the tests on macOS, builds the installer and publishes a GitHub Release with generated notes, `LyricFlow.pkg` and `LyricFlow.pkg.sha256`. Direct pushes skip the build and release. The publish job needs permission to write repository contents.

The workflow adds its run number to the patch and build numbers in `pubspec.yaml`. For example, run 1 with base `1.0.0+1` produces `v1.0.1` (build 2). Skipped and failed runs can leave gaps. Re-run a failed workflow to retry the same version. Local builds keep the declared version.

Verify both downloaded files in the same directory with `shasum -a 256 -c LyricFlow.pkg.sha256`.

## Limitations

- LyricFlow uses the bundled media-control 0.9.1 / MediaRemoteAdapter to read system media info, through the private MediaRemote interface. Sync may fail after a system update or when a player does not publish media info.
- It does not use Accessibility, screenshots, or client injection.
- Online lyric APIs are not guaranteed to stay stable or cover every song.
- When both windows are hidden, media listening and audio capture pause.

## Third-party components

media-control and MediaRemoteAdapter are licensed under BSD 3-Clause. See [`tool/Media-LICENSE.txt`](tool/Media-LICENSE.txt).

## License

LyricFlow is licensed under the [Apache License 2.0](LICENSE).
