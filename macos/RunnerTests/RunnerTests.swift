import Cocoa
import Testing
@testable import LyricFlow

struct RunnerTests {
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
  func unlockWhileLyricsIgnoreClicks() async throws {
    let window = try #require(NSApp.windows.compactMap { $0 as? MainFlutterWindow }.first)
    defer {
      window.setLocked(false)
      window.showPanel()
    }
    // A cold start must not require opening settings or pressing Show Lyrics.
    let overlay = window.lyricsWindow
    for _ in 0..<200 {
      if overlay.isVisible && overlay.alphaValue > 0 && window.lockButtonTop != nil { break }
      try await Task.sleep(for: .milliseconds(25))
    }
    try #require(overlay.isVisible && overlay.alphaValue > 0)
    #expect(!window.isVisible)
    window.pauseUnlockWatch()
    window.updateUnlockButton(at: NSPoint(x: overlay.frame.maxX + 10, y: overlay.frame.midY))
    #expect(overlay.ignoresMouseEvents)
    window.setLocked(false)
    #expect(!overlay.ignoresMouseEvents)
    let center = NSPoint(x: overlay.frame.midX, y: overlay.frame.midY)
    let outside = NSPoint(x: overlay.frame.maxX + 20, y: center.y)
    for _ in 0..<20 {
      window.setLocked(true)
      window.pauseUnlockWatch()
      #expect(overlay.ignoresMouseEvents)
      #expect(!window.ignoresMouseEvents)
      window.updateUnlockButton(at: outside)
      #expect(!window.unlockButtonVisible)
      window.updateUnlockButton(at: center)
      #expect(window.unlockButtonVisible && overlay.ignoresMouseEvents)
      let iconY = overlay.frame.midY > (overlay.screen?.visibleFrame.midY ?? 0)
        ? overlay.frame.minY + 16 : overlay.frame.maxY - (window.lockButtonTop ?? 0) - 16
      window.updateUnlockButton(at: NSPoint(x: center.x, y: iconY))
      #expect(!overlay.ignoresMouseEvents)
      window.updateUnlockButton(at: center)
      #expect(overlay.ignoresMouseEvents)
      let point = NSPoint(x: center.x, y: iconY)
      window.updateUnlockButton(at: point)
      #expect(!overlay.canBecomeKey && !overlay.canBecomeMain)
      for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
        let event = try #require(NSEvent.mouseEvent(
          with: type, location: overlay.convertPoint(fromScreen: point), modifierFlags: [],
          timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: overlay.windowNumber,
          context: nil, eventNumber: 1, clickCount: 1, pressure: 1))
        overlay.sendEvent(event)
      }
      #expect(!window.unlockButtonVisible && !overlay.ignoresMouseEvents)
      #expect(!window.isVisible && overlay.isVisible)
      await Task.yield()
    }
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
