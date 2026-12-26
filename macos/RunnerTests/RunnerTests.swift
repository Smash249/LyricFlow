import Cocoa
import Testing
@testable import LyricFlow

struct RunnerTests {
  @Test func nativeDockPathsUseTheDockBaseline() {
    let full = DockSpectrumRenderer(width: 810, bands: Array(repeating: 1, count: 48))
    var peaks: [CGFloat] = []
    full.draw(.mountains) { path, _ in peaks.append(path.boundingBoxOfPath.maxY) }
    #expect(peaks.count == 3)
    #expect(abs((peaks.first ?? 0) - 37) < 0.01)
    full.draw(.bars) { path, _ in
      let rect = path.boundingBoxOfPath
      #expect(abs(rect.midX - 405) < 0.01)
      #expect(abs(rect.maxY - 25.96) < 0.01)
      #expect(rect.minY == 0)
    }
    full.draw(.matrix) { path, _ in
      #expect(path.boundingBoxOfPath.maxY <= 40)
      #expect(path.boundingBoxOfPath.minY >= 0)
    }
    let silent = DockSpectrumRenderer(width: 810, bands: [])
    var draws = 0
    silent.draw(.bars) { _, _ in draws += 1 }
    #expect(draws == 0)
  }

  @Test func searchExpandsLeftAndRestoresDraggedPanel() {
    let screen = NSRect(x: -1600, y: 0, width: 1600, height: 900)
    let panel = NSRect(x: -1200, y: 80, width: 844, height: 720)
    let layout = SearchLayout(panel: panel, visible: screen, width: 300)
    #expect(layout.expanded.maxX == panel.maxX)
    #expect(layout.expanded.width == 1144)
    let moved = layout.expanded.offsetBy(dx: 24, dy: 12)
    #expect(layout.restore(from: moved, visible: screen) == panel.offsetBy(dx: 24, dy: 12))
    let narrow = NSRect(x: -1250, y: 0, width: 1024, height: 900)
    let constrained = SearchLayout(panel: panel, visible: narrow, width: 300)
    #expect(narrow.contains(constrained.expanded))
    #expect(constrained.restore(from: constrained.expanded, visible: narrow) == panel)
  }

  @Test func coverSurvivesPartialPlaybackUpdates() {
    var key = CoverKey(.qq, ["title": "Song", "contentItemIdentifier": "stream"])
    let full = CoverKey(.qq, ["title": "Song ", "artist": "A", "album": "Live",
                              "contentItemIdentifier": "poll"])
    let enriched = key.merge(full)
    #expect(enriched)
    let partial = key.merge(CoverKey(.qq, ["title": "Song", "album": " "]))
    #expect(partial)
    #expect(key.matches(full))
    #expect(!key.matches(CoverKey(.qq, ["title": "Song", "album": "Studio"])))
    #expect(!key.matches(CoverKey(.qq, ["title": "Song", "artist": "B"])))
    #expect(!key.matches(CoverKey(.qq, ["title": "Next"])))
    #expect(!key.matches(CoverKey(.spotify, ["title": "Song"])))
  }

  @Test @MainActor
  func trayShowsPerformanceAndQuitOnly() throws {
    let window = try #require(NSApp.windows.compactMap { $0 as? MainFlutterWindow }.first)
    let items = window.trayMenu().items.filter { !$0.isSeparatorItem }
    try #require(items.map(\.title) == ["性能监测", "退出"])
    let stats = try #require(items[0].submenu)
    #expect(stats.items.filter { $0.title.contains("慢帧") }.count == 3)
    #expect(stats.items.last?.title == "重置统计")
    #expect(items[1].target === NSApp)
    #expect(items[1].action == #selector(NSApplication.terminate(_:)))
  }

  @Test func dockEdgesUseTheTileRowOnEitherDisplay() {
    for origin in [0, -1920] {
      let frame = NSRect(x: origin, y: 0, width: 1920, height: 1080)
      let row = DockBounds.span(in: frame) { x in
        x >= frame.midX - 511 && x < frame.midX + 511
      }
      #expect(row.width == 1022)
      #expect(row.midX == frame.midX)
    }
  }

  @Test func stallsCountOnceUntilRecoveryAndIgnoreHiddenTime() {
    var time = 0.0
    let monitor = FrameMonitor("测试", clock: { time })
    monitor.check(active: true)
    time = 4
    monitor.check(active: true)
    time = 10
    monitor.check(active: true)
    #expect(monitor.summary.contains("停顿 1 · 等待画面恢复"))
    monitor.record(["frames": 8, "slow": 1, "worstUs": 35000])
    #expect(monitor.summary.contains("慢帧 1/8 · 峰值 35 ms · 停顿 1"))
    #expect(!monitor.summary.contains("等待画面恢复"))
    monitor.check(active: false)
    time = 60
    monitor.check(active: true)
    #expect(monitor.summary.contains("停顿 1"))
    time = 65
    monitor.check(active: true)
    #expect(monitor.summary.contains("停顿 2"))
    monitor.reset()
    #expect(monitor.summary.contains("慢帧 0/0 · 峰值 0 ms · 停顿 0"))
  }

  @Test @MainActor
  func lockedOverlayPassesClicksOutsideHoldPanel() async throws {
    let window = try #require(NSApp.windows.compactMap { $0 as? MainFlutterWindow }.first)
    defer {
      window.setLocked(false)
      window.showPanel()
    }
    // A cold start must not require opening settings or pressing Show Lyrics.
    let overlay = window.lyricsWindow
    for _ in 0..<200 {
      if window.desktop { break }
      try await Task.sleep(for: .milliseconds(25))
    }
    try #require(window.desktop)
    #expect(!window.isVisible)
    #expect(overlay.ignoresMouseEvents)
    #expect(!overlay.canBecomeKey && !overlay.canBecomeMain)
    for _ in 0..<20 {
      window.setLocked(false)
      #expect(overlay.ignoresMouseEvents == (overlay.alphaValue == 0))
      #expect(overlay.childWindows?.isEmpty != false)
      window.setLocked(true)
      #expect(overlay.ignoresMouseEvents)
      if overlay.alphaValue == 0 {
        #expect(overlay.childWindows?.isEmpty != false)
      } else if let target = overlay.childWindows?.first {
        #expect(target.frame.size == NSSize(width: 80, height: 28))
        #expect(target.frame.midX == overlay.frame.midX)
      }
      #expect(!window.isVisible)
      #expect(window.desktop)
      await Task.yield()
    }
  }

  @Test @MainActor func lazyLyricsContentPreservesPositionAndSize() {
    let target = NSRect(x: 120, y: 80, width: 860, height: 224)
    let panel = LyricsWindow(contentRect: target, styleMask: .borderless,
                             backing: .buffered, defer: false)
    let controller = NSViewController()
    controller.view = NSView(frame: .zero)
    panel.installContent(controller)
    #expect(panel.frame == target)
    #expect(controller.view.frame.size == target.size)
  }

  @Test @MainActor func detachedSpectrumDoesNotCopyBandsToStaticLyrics() {
    #expect(!MainFlutterWindow.needsBands(["dockSpectrum": true, "motion": 2]))
    #expect(MainFlutterWindow.needsBands(["dockSpectrum": true, "motion": 1]))
    #expect(!MainFlutterWindow.needsBands(["wave": 3, "motion": 2]))
    #expect(MainFlutterWindow.needsBands(["wave": 4]))
  }

  @Test func holdWithinLyricsTarget() {
    var hold = LyricsHold()
    func sample(_ time: Double, _ x: CGFloat, down: Bool = true) -> LyricsHold.Action {
      hold.sample(NSPoint(x: x, y: 110), inside: (0..<860).contains(x), pressed: down, now: time)
    }
    #expect(sample(0, -10) == .none)
    #expect(sample(1, 200) == .none)
    #expect(sample(2, 200, down: false) == .none)
    #expect(sample(3, 200) == .start)
    #expect(sample(3.2, 200, down: false) == .cancel)
    #expect(sample(4, 200) == .start)
    #expect(sample(4.2, 240) == .cancel)
    #expect(sample(5, 240) == .none)
    #expect(sample(6, 240, down: false) == .none)
    #expect(sample(7, 2) == .start)
    #expect(sample(7.2, -1) == .cancel)
    #expect(sample(8, -1, down: false) == .none)
    #expect(sample(9, 700) == .start)
    #expect(sample(9.79, 702) == .none)
    #expect(sample(9.8, 701) == .unlock)
    #expect(sample(10, 701) == .none)
  }
}

struct PlayerSelectionTests {
  @Test func automaticHandoff() {
    var state = PlayerSelection()
    #expect(state.preferred == nil)
    #expect(state.active == nil)
    #expect(!state.playing)
    let started = state.accept(.netease, playing: true, foreground: true)
    #expect(started)
    let pausedOther = state.accept(.qq, playing: false, foreground: true)
    #expect(!pausedOther)
    let background = state.accept(.apple, playing: true, foreground: false)
    #expect(!background)
    let handoff = state.accept(.spotify, playing: true, foreground: true)
    #expect(handoff)
    #expect(state.nextPoll([.netease, .spotify]) == .spotify)
    let paused = state.accept(.spotify, playing: false, foreground: true)
    #expect(paused)
    let fallback = state.accept(.qq, playing: true, foreground: false)
    #expect(fallback)
    #expect(state.active == .qq)
    #expect(MusicPlayer.identify(["bundleIdentifier": "com.apple.Safari"]) == nil)
  }

  @Test func pinnedClient() {
    for player in MusicPlayer.allCases {
      var state = PlayerSelection(preferred: player)
      #expect(state.preferred == player)
      #expect(state.active == nil)
      #expect(!state.playing)
      #expect(state.nextPoll([]) == nil)
      #expect(state.nextPoll(MusicPlayer.allCases) == player)
      for other in MusicPlayer.allCases {
        let accepted = state.accept(other, playing: true, foreground: true)
        #expect(accepted == (player == other))
      }
      #expect(state.active == player)
    }
  }
}
