import Cocoa
import FlutterMacOS

class MainFlutterWindow: NSWindow {
  let settingsFrames = FrameMonitor("配置")
  let lyricsFrames = FrameMonitor("歌词")
  enum OverlayState { case disabled, waiting, playing }
  var overlayState = OverlayState.disabled
  var desktop: Bool { overlayState != .disabled }
  var playing: Bool { overlayState == .playing }
  var rendersLyrics: Bool { playing && overlayReady }
  var needsLyricBands = false
  var overlapsSettings: Bool {
    guard desktop else { return false }
    guard pinned else { return false }
    return frame.intersects(overlay.frame)
  }
  var overlayChannel: FlutterMethodChannel?
  var overlayReady = false
  var overlayReleaseTimer: Timer?
  lazy var overlay: LyricsWindow = {
    let window = LyricsWindow(contentRect: NSRect(x: 0, y: 0, width: 860, height: 224),
      styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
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
    window.alphaValue = 0
    NotificationCenter.default.addObserver(self, selector: #selector(saveOverlayPosition),
      name: NSWindow.didMoveNotification, object: window)
    NotificationCenter.default.addObserver(self, selector: #selector(screenChanged),
      name: NSWindow.didChangeScreenNotification, object: window)
    return window
  }()

  // The Flutter surface stays click-through while locked. Only this small
  // child panel receives presses, without polling or forwarding system clicks.
  var holdCenter: CGFloat?
  lazy var holdPanel: LyricsWindow = {
    let panel = LyricsWindow(contentRect: NSRect(x: 0, y: 0, width: 80, height: 28),
      styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    panel.locked = true
    panel.onPress = { [weak self] event in self?.handleLockedPress(event) }
    panel.isOpaque = false
    panel.backgroundColor = NSColor.black.withAlphaComponent(0.01)
    panel.hasShadow = false
    panel.hidesOnDeactivate = false
    panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    return panel
  }()

  let playback = Playback()
  let spectrum = Spectrum()
  let dockSpectrum = DockSpectrumPanel()
  var previewDockRatio: CGFloat?
  var lastDockTop: CGFloat?
  var dockGap: Double?
  var dockLift: CGFloat = 0

  var previewUsesDock = false
  var dockTimer: Timer?

  var channel: FlutterMethodChannel!
  var tray: NSStatusItem!
  var timer: Timer?
  var audio = false
  var hidden = false
  var toolbarBelow = false
  var didStart = false
  var locked = false
  var unlockTimer: Timer?
  var unlockGesture = LyricsHold()
  var lyricsWindow: NSWindow { overlay }
  var pinned = true
  var overlayFrame: NSRect?
  var menuLabels = [String: String]()
  let defaults = UserDefaults.standard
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
      let lyrics = self.rendersLyrics && self.needsLyricBands
      self.dockSpectrum.displayNative(bands)
      guard self.isVisible || lyrics || self.dockSpectrum.needsFlutterBands else { return }
      // Share a packed buffer instead of bridging 48 boxed numbers per panel.
      let packet = bands.withUnsafeBytes { FlutterStandardTypedData(float64: Data($0)) }
      self.dockSpectrum.display(packet)
      if self.isVisible { self.channel.invokeMethod("bands", arguments: packet) }
      if lyrics { self.overlayChannel?.invokeMethod("bands", arguments: packet) }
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
    overlayReleaseTimer?.invalidate()
    playback.stop()
    spectrum.stop()
  }

  @objc private func screenChanged() {
    syncDockLayout(force: true)
    if desktop { updateToolbar() }
  }

  func drag(_ window: NSWindow) {
    if let event = NSApp.currentEvent, event.type == .leftMouseDown || event.type == .leftMouseDragged {
      window.performDrag(with: event)
    }
  }

  func refresh() {
    guard !hidden else { return }
    lyricsFrames.check(active: rendersLyrics && overlay.occlusionState.contains(.visible))
    dockSpectrum.checkFrames()
    playback.refresh()
    if audio { spectrum.refresh() }
  }

  func resumeIfHidden() {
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

  private var searchLayout: SearchLayout?

  func setSearchWidth(_ width: CGFloat) {
    guard let visible = (screen ?? NSScreen.main)?.visibleFrame else { return }
    if width > 0 {
      guard searchLayout == nil else { return }
      let layout = SearchLayout(panel: frame, visible: visible, width: width)
      searchLayout = layout
      setFrame(layout.expanded, display: true)
    } else if let layout = searchLayout {
      searchLayout = nil
      setFrame(layout.restore(from: frame, visible: visible), display: true)
    }
    updateOverlayLevel()
  }

  @objc func showPanel() {
    if isVisible && searchLayout != nil {
      NSApp.activate(ignoringOtherApps: true)
      makeKeyAndOrderFront(nil)
      return
    }
    playback.panelVisible = true
    resumeIfHidden()
    level = .normal
    collectionBehavior = [.moveToActiveSpace]
    hasShadow = true
    let pointer = NSEvent.mouseLocation
    let target = NSScreen.screens.first { $0.frame.contains(pointer) } ?? screen ?? NSScreen.main
    guard let visible = target?.visibleFrame else { return }
    let w = min(1000, visible.width), h = min(680, visible.height)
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
    if overlapsSettings { level = .floating }
  }

  override func resignKey() {
    super.resignKey()
    level = .normal
  }

  func hidePanel() {
    playback.panelVisible = false
    orderOut(nil)
    searchLayout = nil
    updateDockWatch()
    channel.invokeMethod("hidden", arguments: nil)
    pauseIfHidden()
  }

  func pauseIfHidden() {
    guard !desktop && !isVisible else { return }
    hidden = true
    playback.stop()
    spectrum.stop()
  }
}
