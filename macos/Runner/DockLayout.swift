import Cocoa
import FlutterMacOS

extension MainFlutterWindow {
  // Apply the slider on a mode or value change only. Ordinary playback
  // snapshots must not undo a manual drag.
  func applyDockGap(_ style: [String: Any]) {
    let enabled = style["dockSpectrum"] as? Bool == true
    let gap = enabled ? (style["dockGap"] as? NSNumber)?.doubleValue : nil
    guard gap != dockGap, let row = dockSpectrum.bounds.measure()?.rect else { return }
    let previousY = row.maxY + dockLift
    dockGap = gap
    dockLift = enabled ? (style["dockLift"] as? NSNumber)?.doubleValue ?? 0 : 0
    guard overlay.screen?.frame == dockSpectrum.bounds.display else { return }
    if !enabled && abs(overlay.frame.minY - previousY) >= 1 { return }
    moveLyrics(to: row.maxY + dockLift)
  }

  private func moveLyrics(to y: CGFloat) {
    guard overlay.frame.minY != y else { return }
    overlay.setFrameOrigin(NSPoint(x: overlay.frame.minX, y: y))
  }

  // Dock tile changes don't always trigger a screen-parameters notification.
  // Use common modes so a resize is independent of playback and event tracking.
  func updateDockWatch() {
    guard (playing && dockGap != nil) || (isVisible && previewUsesDock) else {
      dockTimer?.invalidate()
      dockTimer = nil
      if !desktop || dockGap == nil { lastDockTop = nil }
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

  func syncDockLayout(force: Bool = false) {
    guard dockTimer != nil, let measured = dockSpectrum.bounds.measure(force: force) else { return }
    if dockSpectrum.isVisible { dockSpectrum.reposition(to: measured.rect) }
    if desktop && dockGap != nil {
      // Follow a resizing Dock only while the user has left the lyrics at its edge.
      let top = measured.rect.maxY
      if let lastDockTop, top != lastDockTop,
         abs(overlay.frame.minY - lastDockTop - dockLift) < 1,
         overlay.screen?.frame == dockSpectrum.bounds.display {
        moveLyrics(to: top + dockLift)
      }
      lastDockTop = top
    } else {
      lastDockTop = nil
    }
    guard isVisible, previewUsesDock, measured.ratio != previewDockRatio else { return }
    previewDockRatio = measured.ratio
    channel.invokeMethod("dockRatio", arguments: Double(measured.ratio))
  }

}
