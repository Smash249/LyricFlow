import Cocoa
import FlutterMacOS

extension MainFlutterWindow {
  func updateToolbar(force: Bool = false) {
    guard overlayReady, let visible = (overlay.screen ?? NSScreen.main)?.visibleFrame else { return }
    // AppKit coordinates increase upwards. Keep the current side near the midpoint.
    let delta = overlay.frame.midY - visible.midY
    let below = abs(delta) < 24 && !force ? toolbarBelow : delta > 0
    guard force || below != toolbarBelow else { return }
    toolbarBelow = below
    overlayChannel?.invokeMethod("toolbarBelow", arguments: below)
  }

  @objc func saveOverlayPosition() {
    guard desktop else { return }
    updateToolbar()
    guard !overlay.frame.isEmpty else { return }
    overlayFrame = overlay.frame
    defaults.set(NSStringFromRect(overlay.frame), forKey: "overlay")
  }

  func handleOverlay(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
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
    case "holdCenter":
      if let center = call.arguments as? Double {
        holdCenter = center
        updateHitArea()
      }
    case "lock": setLocked(true)
    case "drag": if desktop && !locked { overlay.dragLyrics() }
    default: result(FlutterMethodNotImplemented); return
    }
    result(nil)
  }

  func connectOverlay() {
    overlayChannel?.invokeMethod("locked", arguments: locked)
    updateToolbar(force: true)
    channel.invokeMethod("overlayVisible", arguments: true)
  }

  func updateOverlayLevel() {
    if isKeyWindow { level = overlapsSettings ? .floating : .normal }
    overlay.level = pinned ? .floating :
      NSWindow.Level(rawValue: Int(CGWindowLevelForKey(.desktopIconWindow)) + 1)
    dockSpectrum.setLevel(overlay.level)
    if holdPanel.parent != nil { holdPanel.level = overlay.level }
  }

  @objc func showLyrics() {
    resumeIfHidden()
    let visible = (screen ?? NSScreen.main ?? NSScreen.screens[0]).visibleFrame
    overlayState = .waiting
    overlay.alphaValue = 0
    updateOverlayLevel()
    let width = min(860, visible.width)
    var rect = NSRect(x: visible.midX - width / 2, y: visible.minY, width: width, height: 224)
    if let saved = overlayFrame, !saved.isEmpty,
       NSScreen.screens.contains(where: { $0.visibleFrame.contains(saved) }) {
      // Migrate the old centered default without discarding a dragged position.
      if abs(saved.midX - visible.midX) > 1 || abs(saved.minY - visible.minY - 18) > 1 {
        rect = saved
      }
    }
    overlay.setFrame(rect, display: true)
    // Lock before the first frame, including when reusing the panel.
    locked = true
    applyLock()
    channel.invokeMethod("locked", arguments: true)
    // Subscribe to the metadata engine first. Rendering starts on demand.
    channel.invokeMethod("overlayVisible", arguments: true)
    hidePanel()
  }

  func setLocked(_ value: Bool) {
    guard locked != value else { return }
    locked = value
    // Publish the new icon state before hiding the completed hold ring.
    channel.invokeMethod("locked", arguments: locked)
    if desktop && overlayReady {
      overlayChannel?.invokeMethod("locked", arguments: locked)
      // Resync playback without showing or activating the settings window.
      if !locked { channel.invokeMethod("syncPlayback", arguments: nil) }
    }
    applyLock()
  }

  private func applyLock() {
    stopUnlockWatch()
    updateHitArea()
  }

  func updateHitArea() {
    let active = playing && overlay.alphaValue > 0
    overlay.ignoresMouseEvents = !active || locked
    guard active, locked, let center = holdCenter else {
      if holdPanel.parent != nil {
        overlay.removeChildWindow(holdPanel)
        holdPanel.orderOut(nil)
      }
      return
    }
    let frame = overlay.frame
    let origin = NSPoint(x: frame.midX - holdPanel.frame.width / 2,
                         y: frame.maxY - center - holdPanel.frame.height / 2)
    if holdPanel.frame.origin != origin { holdPanel.setFrameOrigin(origin) }
    if holdPanel.parent == nil {
      holdPanel.level = overlay.level
      overlay.addChildWindow(holdPanel, ordered: .above)
      holdPanel.orderFrontRegardless()
    }
  }

  func handleLockedPress(_ event: NSEvent) {
    guard rendersLyrics else { return }
    guard locked else { return }
    if event.type == .leftMouseDown {
      stopUnlockWatch()
    } else if !unlockGesture.active { return }
    let point = holdPanel.convertPoint(toScreen: event.locationInWindow)
    sampleHold(point, now: event.timestamp)
    if event.type == .leftMouseUp { stopUnlockWatch() }
  }

  private func sampleHold(_ point: NSPoint, now: TimeInterval) {
    let inside = holdPanel.isVisible && holdPanel.frame.contains(point)
    switch unlockGesture.sample(point, inside: inside, pressed: true, now: now) {
    case .start:
      overlayChannel?.invokeMethod("unlockHold", arguments: LyricsHold.durationMs)
      let timer = Timer(timeInterval: Double(LyricsHold.durationMs) / 1000, repeats: false) { [weak self] timer in
        guard let self, self.unlockTimer === timer else { return }
        guard NSEvent.pressedMouseButtons & 1 != 0 else { self.stopUnlockWatch(); return }
        self.sampleHold(NSEvent.mouseLocation, now: ProcessInfo.processInfo.systemUptime)
      }
      unlockTimer = timer
      RunLoop.main.add(timer, forMode: .common)
    case .cancel:
      overlayChannel?.invokeMethod("unlockHold", arguments: 0)
      stopUnlockWatch()
    case .unlock: setLocked(false)
    case .none: break
    }
  }

  func stopUnlockWatch() {
    unlockTimer?.invalidate()
    unlockTimer = nil
    if unlockGesture.active { overlayChannel?.invokeMethod("unlockHold", arguments: 0) }
    unlockGesture = LyricsHold()
  }

  func hideOverlay() {
    guard desktop else { return }
    overlayState = .disabled
    setLocked(false)
    lyricsFrames.check(active: false)
    dockSpectrum.hide()
    updateDockWatch()
    level = .normal
    stopUnlockWatch()
    overlay.orderOut(nil)
    overlayChannel?.invokeMethod("hidden", arguments: nil)
    scheduleOverlayRelease()
    channel.invokeMethod("overlayVisible", arguments: false)
    pauseIfHidden()
  }

}
