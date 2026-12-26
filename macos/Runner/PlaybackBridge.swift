import Cocoa
import FlutterMacOS

extension MainFlutterWindow {
  func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    switch call.method {
    case "init":
      var settings = defaults.dictionary(forKey: "settings") ?? [:]
      previewUsesDock = settings["dockSpectrum"] as? Bool == true
      previewDockRatio = previewUsesDock ? dockSpectrum.bounds.measure()?.ratio : nil
      settings["dockRatio"] = previewDockRatio.map { Double($0) }
      var icons = [String: FlutterStandardTypedData]()
      for player in MusicPlayer.allCases {
        if let data = player.icon { icons[player.rawValue] = FlutterStandardTypedData(bytes: data) }
      }
      settings["playerIcons"] = icons
      settings["background"] = !isVisible
      result(settings)
      playback.configure(settings["player"] as? String)
      // Start only once, after Dart has installed the playback channel handler.
      if !didStart {
        didStart = true
        DispatchQueue.main.async { [weak self] in self?.showLyrics() }
      }
      updateDockWatch()
      refresh()
      timer?.invalidate()
      timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
        self?.refresh()
      }
      return
    case "musicLaunchStatus":
      result(MusicLoginItem.state)
      return
    case "setMusicLaunch":
      guard let enabled = call.arguments as? Bool else {
        result(FlutterError(code: "bad_argument", message: nil, details: nil))
        return
      }
      do {
        result(try MusicLoginItem.setEnabled(enabled))
      } catch {
        result(FlutterError(code: "music_launch", message: error.localizedDescription, details: nil))
      }
      return
    case "frameStats": settingsFrames.record(call.arguments)
    case "snapshot": receiveSnapshot(call.arguments)
    case "playbackPosition":
      if rendersLyrics {
        overlayChannel?.invokeMethod("playbackPosition", arguments: call.arguments)
      }
    case "localize":
      menuLabels = call.arguments as? [String: String] ?? [:]
      tray.button?.setAccessibilityLabel(menuLabels["LyricFlow 设置"] ?? "LyricFlow 设置")
    case "save":
      defaults.set(call.arguments, forKey: "settings")
      playback.configure((call.arguments as? [String: Any])?["player"] as? String)
      previewUsesDock = (call.arguments as? [String: Any])?["dockSpectrum"] as? Bool == true
      updateDockWatch()
      pinned = (call.arguments as? [String: Any])?["pinned"] as? Bool ?? true
      if desktop { updateOverlayLevel() }
    case "capture":
      audio = call.arguments as? Bool ?? false
      if audio { spectrum.refresh() } else { spectrum.stop() }
    case "searchWidth":
      if let width = call.arguments as? NSNumber { setSearchWidth(CGFloat(width.doubleValue)) }
    case "hide": hidePanel()
    case "desktop":
      pinned = call.arguments as? Bool ?? true
      showLyrics()
    case "hideOverlay": hideOverlay()
    case "drag": drag(self)
    case "previousTrack", "nextTrack", "togglePlayback":
      guard let action = Playback.Transport(rawValue: call.method),
            let id = call.arguments as? String, let player = MusicPlayer(rawValue: id) else {
        result(false)
        return
      }
      playback.control(player, action: action) { result($0) }
      return
    default: result(FlutterMethodNotImplemented); return
    }
    result(nil)
  }

  // Brief pauses keep the surface warm. A longer pause releases the engine,
  // leaving the independent metadata listener ready to restart it.
  func scheduleOverlayRelease() {
    guard overlayChannel != nil, overlayReleaseTimer == nil else { return }
    overlayReleaseTimer = Timer.scheduledTimer(withTimeInterval: 20, repeats: false) { [weak self] _ in
      guard let self else { return }
      self.overlayReleaseTimer = nil
      guard !self.playing else { return }
      self.lyricsFrames.detach()
      self.overlayChannel?.setMethodCallHandler(nil)
      self.overlayChannel = nil
      self.overlayReady = false
      self.holdCenter = nil
      self.overlay.orderOut(nil)
      self.overlay.releaseFlutterContent()
    }
  }

  private func startOverlayEngine() {
    let window = overlay
    let project = FlutterDartProject()
    project.dartEntrypointArguments = ["--lyrics-overlay"]
    let engine = FlutterEngine(name: "LyricsOverlay", project: project, allowHeadlessExecution: false)
    let controller = FlutterViewController(engine: engine, nibName: nil, bundle: nil)
    controller.backgroundColor = .clear
    controller.mouseTrackingMode = .always
    window.installContent(controller)
    let bridge = FlutterMethodChannel(name: "lyric_flow", binaryMessenger: controller.engine.binaryMessenger)
    overlayChannel = bridge
    bridge.setMethodCallHandler { [weak self] call, result in
      self?.handleOverlay(call, result)
    }
    window.orderFrontRegardless()
  }

  static func needsBands(_ style: [String: Any]) -> Bool {
    if style["motion"] as? Int != 2 { return true }
    if style["dockSpectrum"] as? Bool == true { return false }
    return style["wave"] as? Int != 3
  }

  func receiveSnapshot(_ arguments: Any?) {
    guard desktop, let snapshot = arguments as? [String: Any],
          let style = snapshot["look"] as? [String: Any] else { return }
    let rate = snapshot["rate"] as? Double ?? 0
    let hasPlayback = snapshot["track"] != nil && rate > 0
    let previous = overlayState
    overlayState = hasPlayback ? .playing : .waiting
    let capturing = snapshot["capture"] as? Bool == true
    needsLyricBands = Self.needsBands(style)
    applyDockGap(style)
    dockSpectrum.update(style, capture: playing && capturing, level: overlay.level)
    updateDockWatch()
    guard playing else {
      scheduleOverlayRelease()
      guard previous == .playing else { return }
      stopUnlockWatch()
      overlay.alphaValue = 0
      updateHitArea()
      overlayChannel?.invokeMethod("hidden", arguments: nil)
      return
    }
    overlayReleaseTimer?.invalidate()
    overlayReleaseTimer = nil
    if overlayChannel == nil {
      // overlayReady requests a full snapshot including any cached lines.
      startOverlayEngine()
      return
    }
    guard overlayReady else { return }
    if previous == .waiting {
      // A song can change while paused. Request its full lyrics, not just a time delta.
      connectOverlay()
      return
    }
    overlayChannel?.invokeMethod("snapshot", arguments: arguments) { [weak self] _ in
      guard let self, self.rendersLyrics else { return }
      self.overlay.alphaValue = 1
      if !self.overlay.isVisible { self.overlay.orderFrontRegardless() }
      self.updateHitArea()
    }
  }

}

// Keep the settings section in place when there is room to its left.
struct SearchLayout {
  let panel: NSRect
  let expanded: NSRect

  init(panel: NSRect, visible: NSRect, width: CGFloat) {
    self.panel = panel
    let total = min(panel.width + width, visible.width)
    let x = max(visible.minX, min(panel.maxX, visible.maxX) - total)
    expanded = NSRect(x: x, y: panel.minY, width: total, height: panel.height)
  }

  func restore(from current: NSRect, visible: NSRect) -> NSRect {
    // Preserve any drag since expansion, without retaining the screen-edge adjustment.
    let x = panel.minX + current.minX - expanded.minX
    let left = max(visible.minX, min(x, visible.maxX - panel.width))
    return NSRect(x: left, y: current.minY, width: panel.width, height: panel.height)
  }
}

// AppKit can retain a detached view. Explicitly detach it from the
// non-headless engine as well so the engine shuts down immediately.
extension NSPanel {
  func releaseFlutterContent() {
    let controller = contentViewController as? FlutterViewController
    controller?.engine.viewController = nil
    contentViewController = nil
  }
}
