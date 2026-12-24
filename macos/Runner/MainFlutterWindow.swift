import Cocoa
import FlutterMacOS
import UniformTypeIdentifiers

// Clicking the overlay must not activate the hidden settings engine or take
// keyboard focus from the app under the lyrics.
private final class LyricsWindow: NSPanel {
  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }
  private var dragStart: NSEvent?
  var unlockRect: NSRect?
  var onUnlock: (() -> Void)?
  private var unlocking = false

  // The Flutter hit test returns asynchronously, after NSApp.currentEvent may change.
  override func sendEvent(_ event: NSEvent) {
    switch event.type {
    case .leftMouseDown:
      // While locked the icon is the only interactive area. Consume the
      // entire click here so no half-gesture reaches Flutter or window drag.
      unlocking = unlockRect?.contains(event.locationInWindow) == true
      if unlocking { dragStart = nil; return }
      dragStart = event
    case .leftMouseDragged where unlocking:
      return
    case .leftMouseUp:
      dragStart = nil
      if unlocking {
        unlocking = false
        if unlockRect?.contains(event.locationInWindow) == true { onUnlock?() }
        return
      }
    default: break
    }
    super.sendEvent(event)
  }

  func dragLyrics() {
    guard !ignoresMouseEvents, let event = dragStart, NSEvent.pressedMouseButtons & 1 != 0 else { return }
    dragStart = nil
    performDrag(with: event)
  }
}

class MainFlutterWindow: NSWindow {
  private let settingsFrames = FrameMonitor("配置")
  private let lyricsFrames = FrameMonitor("歌词")
  private var playing = false
  private var overlayChannel: FlutterMethodChannel?
  private var overlayReady = false
  private lazy var overlay: LyricsWindow = {
    let window = LyricsWindow(contentRect: NSRect(x: 0, y: 0, width: 860, height: 224),
      styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    window.onUnlock = { [weak self] in self?.setLocked(false) }
    window.hidesOnDeactivate = false
    window.becomesKeyOnlyIfNeeded = true
    window.title = "LyricFlow 桌面歌词"
    window.isOpaque = false
    window.backgroundColor = .clear
    window.hasShadow = false
    window.isReleasedWhenClosed = false
    window.isRestorable = false
    window.acceptsMouseMovedEvents = true
    window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    let controller = FlutterViewController()
    controller.backgroundColor = .clear
    controller.mouseTrackingMode = .always
    window.contentViewController = controller
    RegisterGeneratedPlugins(registry: controller)
    let bridge = FlutterMethodChannel(name: "lyric_flow", binaryMessenger: controller.engine.binaryMessenger)
    overlayChannel = bridge
    bridge.setMethodCallHandler { [weak self] call, result in
      self?.handleOverlay(call, result)
    }
    NotificationCenter.default.addObserver(self, selector: #selector(saveOverlayPosition),
      name: NSWindow.didMoveNotification, object: window)
    NotificationCenter.default.addObserver(self, selector: #selector(screenChanged),
      name: NSWindow.didChangeScreenNotification, object: window)
    return window
  }()

  private let playback = Playback()
  private let spectrum = Spectrum()
  private let dockSpectrum = DockSpectrumPanel()
  private var previewDockRatio: CGFloat?
  private var lastDockTop: CGFloat?

  private var previewUsesDock = false
  private var dockTimer: Timer?

  // Dock tile changes don't always trigger a screen-parameters notification.
  // Use common modes so a resize is independent of playback and event tracking.
  private func updateDockWatch() {
    guard dockSpectrum.isVisible || (isVisible && previewUsesDock) else {
      dockTimer?.invalidate()
      dockTimer = nil
      lastDockTop = nil
      return
    }
    guard dockTimer == nil else { return }
    let watch = Timer(timeInterval: 0.1, repeats: true) { [weak self] _ in
      self?.syncDockLayout()
    }
    watch.tolerance = 0.01
    RunLoop.main.add(watch, forMode: .common)
    dockTimer = watch
    syncDockLayout(force: true)
  }

  private func syncDockLayout(force: Bool = false) {
    guard dockTimer != nil, let measured = dockSpectrum.bounds.measure(force: force) else { return }
    if dockSpectrum.isVisible {
      dockSpectrum.reposition(to: measured.rect)
      // Follow a resizing Dock only while the user has left the lyrics at its edge.
      let top = measured.rect.maxY
      if desktop, let lastDockTop, top != lastDockTop,
         abs(overlay.frame.minY - lastDockTop) < 1,
         overlay.screen?.frame == dockSpectrum.bounds.display {
        overlay.setFrameOrigin(NSPoint(x: overlay.frame.minX, y: top))
      }
      lastDockTop = top
    } else {
      lastDockTop = nil
    }
    guard isVisible, previewUsesDock, measured.ratio != previewDockRatio else { return }
    previewDockRatio = measured.ratio
    channel.invokeMethod("dockRatio", arguments: Double(measured.ratio))
  }

  private var channel: FlutterMethodChannel!
  private var tray: NSStatusItem!
  private var timer: Timer?
  private var audio = false
  private var hidden = false
  private var toolbarBelow = false
  private(set) var lockButtonTop: CGFloat?
  private var didStart = false
  private var desktop = false
  private var locked = false
  private var unlockTimer: Timer?
  private(set) var unlockButtonVisible = false
  var lyricsWindow: NSWindow { overlay }
  private var pinned = true
  private var overlayFrame: NSRect?
  private var menuLabels = [String: String]()
  private let defaults = UserDefaults.standard
  override var canBecomeKey: Bool { true }

  override func awakeFromNib() {
    super.awakeFromNib()
    let controller = FlutterViewController()
    controller.backgroundColor = .clear
    controller.mouseTrackingMode = .always
    styleMask = [.borderless]
    acceptsMouseMovedEvents = true
    backgroundColor = .clear
    isOpaque = false
    isReleasedWhenClosed = false
    isRestorable = false
    contentViewController = controller
    RegisterGeneratedPlugins(registry: controller)
    // This window starts offscreen, so viewWillAppear cannot start the playback engine.
    _ = controller.engine.run(withEntrypoint: nil)
    channel = FlutterMethodChannel(name: "lyric_flow", binaryMessenger: controller.engine.binaryMessenger)
    channel.setMethodCallHandler { [weak self] call, result in
      self?.handle(call, result)
    }
    playback.onPlayer = { [weak self] player in
      guard let self else { return }
      self.spectrum.player = player
      if self.audio { self.spectrum.refresh() }
    }
    playback.onArtwork = { [weak self] id, bytes in
      self?.channel.invokeMethod("artwork", arguments: ["coverID": id, "bytes": FlutterStandardTypedData(bytes: bytes)])
    }
    playback.onTrack = { [weak self] in self?.channel.invokeMethod("track", arguments: $0) }
    spectrum.onBands = { [weak self] bands in
      guard let self else { return }
      self.dockSpectrum.display(bands)
      if self.isVisible { self.channel.invokeMethod("bands", arguments: bands) }
      if self.desktop && self.overlayReady { self.overlayChannel?.invokeMethod("bands", arguments: bands) }
    }
    spectrum.onStatus = { [weak self] in self?.channel.invokeMethod("audio", arguments: $0) }
    pinned = defaults.dictionary(forKey: "settings")?["pinned"] as? Bool ?? true
    if let saved = defaults.string(forKey: "overlay") { overlayFrame = NSRectFromString(saved) }
    tray = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    if let button = tray.button {
      let logo = NSApp.applicationIconImage.copy() as! NSImage
      logo.size = NSSize(width: 20, height: 20)
      logo.isTemplate = false
      button.image = logo
      button.imagePosition = .imageOnly
      button.setAccessibilityLabel("LyricFlow 设置")
      button.target = self
      button.action = #selector(trayClicked(_:))
      button.sendAction(on: [.leftMouseUp, .rightMouseUp])
    }
    NotificationCenter.default.addObserver(self, selector: #selector(screenChanged),
      name: NSWindow.didChangeScreenNotification, object: self)
    NotificationCenter.default.addObserver(self, selector: #selector(screenChanged),
      name: NSApplication.didChangeScreenParametersNotification, object: nil)
    NotificationCenter.default.addObserver(self, selector: #selector(shutdown),
      name: NSApplication.willTerminateNotification, object: nil)
    NSWorkspace.shared.notificationCenter.addObserver(self, selector: #selector(wake),
      name: NSWorkspace.didWakeNotification, object: nil)
  }

  @objc private func wake() {
    lyricsFrames.check(active: false)
    dockSpectrum.frames.check(active: false)
    spectrum.stop()
    playback.stop()
    refresh()
  }

  @objc private func shutdown() {
    stopUnlockWatch()
    dockTimer?.invalidate()
    timer?.invalidate()
    playback.stop()
    spectrum.stop()
  }

  @objc private func screenChanged() {
    syncDockLayout(force: true)
    if desktop { updateToolbar() }
  }

  private func updateToolbar(force: Bool = false) {
    guard overlayReady, let visible = (overlay.screen ?? NSScreen.main)?.visibleFrame else { return }
    // AppKit coordinates increase upwards. Keep the current side near the midpoint.
    let delta = overlay.frame.midY - visible.midY
    let below = abs(delta) < 24 && !force ? toolbarBelow : delta > 0
    guard force || below != toolbarBelow else { return }
    toolbarBelow = below
    overlayChannel?.invokeMethod("toolbarBelow", arguments: below)
  }

  @objc private func saveOverlayPosition() {
    guard desktop else { return }
    updateToolbar()
    overlayFrame = overlay.frame
    defaults.set(NSStringFromRect(overlay.frame), forKey: "overlay")
    updateUnlockButton(at: NSEvent.mouseLocation)
  }

  private func handleOverlay(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    switch call.method {
    case "init":
      result(["overlay": true])
      return
    case "frameStats": lyricsFrames.record(call.arguments)
    case "overlayReady":
      overlayReady = true
      if let controller = overlay.contentViewController as? FlutterViewController {
        lyricsFrames.attach(overlay, messenger: controller.engine.binaryMessenger)
      }
      if desktop { connectOverlay() }
    case "panel": showPanel()
    case "lockButtonTop":
      if let top = call.arguments as? Double {
        lockButtonTop = top
        updateUnlockButton(at: NSEvent.mouseLocation)
      }
    case "lock": setLocked(true)
    case "unlock": setLocked(false)
    case "drag": if desktop && !locked { overlay.dragLyrics() }
    default: result(FlutterMethodNotImplemented); return
    }
    result(nil)
  }

  private func connectOverlay() {
    overlayChannel?.invokeMethod("locked", arguments: locked)
    updateToolbar(force: true)
    channel.invokeMethod("overlayVisible", arguments: true)
  }

  private func drag(_ window: NSWindow) {
    if let event = NSApp.currentEvent, event.type == .leftMouseDown || event.type == .leftMouseDragged {
      window.performDrag(with: event)
    }
  }

  private func refresh() {
    guard !hidden else { return }
    lyricsFrames.check(active: desktop && playing && overlayReady && overlay.occlusionState.contains(.visible))
    dockSpectrum.checkFrames()
    playback.refresh()
    if audio { spectrum.refresh() }
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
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
    case "frameStats": settingsFrames.record(call.arguments)
    case "snapshot":
      if desktop && overlayReady {
        if let snapshot = call.arguments as? [String: Any],
           let style = snapshot["look"] as? [String: Any] {
          playing = (snapshot["rate"] as? Double ?? 0) > 0
          dockSpectrum.update(style, capture: snapshot["capture"] as? Bool == true, level: overlay.level)
          updateDockWatch()
        }
        overlayChannel?.invokeMethod("snapshot", arguments: call.arguments) { [weak self] _ in
          guard let self, self.desktop else { return }
          self.overlay.alphaValue = 1
          if !self.overlay.isVisible { self.overlay.orderFrontRegardless() }
        }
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
    case "hide": hidePanel()
    case "desktop":
      pinned = call.arguments as? Bool ?? true
      showLyrics()
    case "hideOverlay": hideOverlay()
    case "unlock": setLocked(false)
    case "drag": drag(self)
    case "import":
      let picker = NSOpenPanel()
      picker.allowedContentTypes = [UTType(filenameExtension: "lrc") ?? .plainText, .plainText]
      picker.beginSheetModal(for: self) { response in
        guard response == .OK, let url = picker.url else { result(nil); return }
        guard let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize,
              size <= 2_000_000, let text = try? String(contentsOf: url, encoding: .utf8)
        else { result(""); return }
        result(text)
      }
      return
    default: result(FlutterMethodNotImplemented); return
    }
    result(nil)
  }

  private func resumeIfHidden() {
    guard hidden else { return }
    hidden = false
    refresh()
  }

  @objc private func trayClicked(_ button: NSStatusBarButton) {
    guard let event = NSApp.currentEvent,
          event.type == .rightMouseUp ||
          (event.type == .leftMouseUp && event.modifierFlags.contains(.control)) else {
      showPanel()
      return
    }
    // A permanent status-item menu would intercept the normal left click.
    NSMenu.popUpContextMenu(trayMenu(), with: event, for: button)
  }

  private var monitors: [FrameMonitor] {
    [settingsFrames, lyricsFrames, dockSpectrum.frames]
  }

  func trayMenu() -> NSMenu {
    let menu = NSMenu()
    let stats = NSMenu(title: menuLabels["性能监测"] ?? "性能监测")
    for monitor in monitors {
      stats.addItem(withTitle: monitor.localizedSummary(menuLabels), action: nil, keyEquivalent: "")
    }
    stats.addItem(.separator())
    stats.addItem(withTitle: menuLabels["重置统计"] ?? "重置统计", action: #selector(resetStats), keyEquivalent: "").target = self
    menu.addItem(withTitle: stats.title, action: nil, keyEquivalent: "").submenu = stats
    menu.addItem(.separator())
    menu.addItem(withTitle: menuLabels["退出"] ?? "退出", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q").target = NSApp
    return menu
  }

  @objc private func resetStats() {
    for monitor in monitors { monitor.reset() }
  }

  @objc func showPanel() {
    playback.panelVisible = true
    resumeIfHidden()
    level = .normal
    collectionBehavior = [.moveToActiveSpace]
    hasShadow = true
    let pointer = NSEvent.mouseLocation
    let target = NSScreen.screens.first { $0.frame.contains(pointer) } ?? screen ?? NSScreen.main
    guard let visible = target?.visibleFrame else { return }
    let w = min(844, visible.width), h = min(720, visible.height)
    let rect = NSRect(x: visible.midX - w / 2, y: visible.midY - h / 2, width: w, height: h)
    setFrame(rect, display: true)
    NSApp.activate(ignoringOtherApps: true)
    makeKeyAndOrderFront(nil)
    updateDockWatch()
    channel.invokeMethod("desktop", arguments: false)
    playback.refresh()
  }

  // A pinned overlay must not intercept clicks on the centered settings panel.
  override func becomeKey() {
    super.becomeKey()
    if desktop && pinned && frame.intersects(overlay.frame) { level = .floating }
  }

  override func resignKey() {
    super.resignKey()
    level = .normal
  }

  private func updateOverlayLevel() {
    if isKeyWindow { level = desktop && pinned && frame.intersects(overlay.frame) ? .floating : .normal }
    overlay.level = pinned ? .floating :
      NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
    dockSpectrum.setLevel(overlay.level)
  }

  @objc func showLyrics() {
    resumeIfHidden()
    let visible = (screen ?? NSScreen.main ?? NSScreen.screens[0]).visibleFrame
    desktop = true
    updateOverlayLevel()
    let width = min(860, visible.width)
    var rect = NSRect(x: visible.midX - width / 2, y: visible.minY, width: width, height: 224)
    if let saved = overlayFrame, NSScreen.screens.contains(where: { $0.visibleFrame.contains(saved) }) {
      // Migrate the old centered default without discarding a dragged position.
      if abs(saved.midX - visible.midX) > 1 || abs(saved.minY - visible.minY - 18) > 1 {
        rect = saved
      }
    }
    overlay.setFrame(rect, display: true)
    // Start click-through before the first frame, including when reusing the panel.
    locked = true
    applyLock()
    channel.invokeMethod("locked", arguments: true)
    if overlayReady {
      connectOverlay()
    } else {
      overlay.alphaValue = 0
      overlay.orderFrontRegardless()
    }
    hidePanel()
  }

  func setLocked(_ value: Bool) {
    guard locked != value else { return }
    locked = value
    applyLock()
    channel.invokeMethod("locked", arguments: locked)
    if desktop && overlayReady {
      overlayChannel?.invokeMethod("locked", arguments: locked)
      // Resync playback without showing or activating the settings window.
      if !locked { channel.invokeMethod("syncPlayback", arguments: nil) }
    }
  }

  private func applyLock() {
    if desktop && overlay.ignoresMouseEvents != locked { overlay.ignoresMouseEvents = locked }
    stopUnlockWatch()
    guard desktop, locked, !hidden else { return }
    // Click-through lyrics get no Flutter hover events, so watch the pointer
    // and reveal only the unlock icon while it is over the lyrics.
    unlockTimer = Timer.scheduledTimer(withTimeInterval: 1.0 / 30, repeats: true) { [weak self] _ in
      self?.updateUnlockButton(at: NSEvent.mouseLocation)
    }
    updateUnlockButton(at: NSEvent.mouseLocation)
  }

  func updateUnlockButton(at point: NSPoint) {
    guard desktop, locked, !hidden, overlayReady else { return }
    let frame = overlay.frame
    let visible = overlay.alphaValue > 0 && frame.contains(point)
    // Match DesktopScreen's 32 pt button. Only this area receives clicks.
    guard let top = toolbarBelow ? frame.height - 32 : lockButtonTop else { return }
    let centerY = frame.maxY - top - 16
    let button = NSRect(x: frame.midX - 16, y: centerY - 16, width: 32, height: 32)
    overlay.unlockRect = overlay.convertFromScreen(button)
    let ignore = !visible || !button.contains(point)
    if overlay.ignoresMouseEvents != ignore { overlay.ignoresMouseEvents = ignore }
    setUnlockVisible(visible)
  }

  private func setUnlockVisible(_ visible: Bool) {
    guard unlockButtonVisible != visible else { return }
    unlockButtonVisible = visible
    overlayChannel?.invokeMethod("unlockVisible", arguments: visible)
  }

  private func stopUnlockWatch() {
    pauseUnlockWatch()
    if overlayReady { overlay.unlockRect = nil }
    setUnlockVisible(false)
  }

  func pauseUnlockWatch() {
    unlockTimer?.invalidate()
    unlockTimer = nil
  }

  private func hidePanel() {
    playback.panelVisible = false
    orderOut(nil)
    updateDockWatch()
    channel.invokeMethod("hidden", arguments: nil)
    pauseIfHidden()
  }

  private func hideOverlay() {
    guard desktop else { return }
    desktop = false
    setLocked(false)
    playing = false
    lyricsFrames.check(active: false)
    dockSpectrum.hide()
    updateDockWatch()
    level = .normal
    stopUnlockWatch()
    overlay.orderOut(nil)
    overlayChannel?.invokeMethod("hidden", arguments: nil)
    channel.invokeMethod("overlayVisible", arguments: false)
    pauseIfHidden()
  }

  private func pauseIfHidden() {
    guard !desktop && !isVisible else { return }
    hidden = true
    playback.stop()
    spectrum.stop()
  }
}
