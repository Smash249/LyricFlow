import Cocoa
import FlutterMacOS

/// A separate click-through panel lets the lyrics move without moving the spectrum.
final class DockSpectrumPanel {
  let bounds = DockBounds()
  let frames = FrameMonitor("Dock 频谱")
  private var lastBands: TimeInterval?
  private var panel: NSPanel?
  private var spectrumRect = NSRect.zero
  var isVisible: Bool { panel?.isVisible == true }
  private var channel: FlutterMethodChannel?
  private var ready = false
  private var releaseTimer: Timer?
  private var style: [String: Any] = [:]

  func update(_ look: [String: Any], capture: Bool, level: NSWindow.Level) {
    guard capture, look["dockSpectrum"] as? Bool == true, look["wave"] as? Int != 3 else {
      hide()
      return
    }
    releaseTimer?.invalidate()
    releaseTimer = nil
    let changed = (style as NSDictionary) != (look as NSDictionary)
    style = look
    if panel == nil { createPanel() }
    guard let panel else { return }
    if panel.level != level { panel.level = level }
    if changed || !panel.isVisible {
      reposition()
      if ready { channel?.invokeMethod("style", arguments: style) }
    }
    if !panel.isVisible { panel.orderFrontRegardless() }
  }

  private func createPanel() {
    guard let row = bounds.measure()?.rect, let display = bounds.display else { return }
    let strip = NSRect(x: display.minX, y: row.maxY, width: display.width, height: 54)
    let window = NSPanel(contentRect: strip,
      styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
    window.title = "LyricFlow Dock 频谱"
    window.isOpaque = false
    window.backgroundColor = .clear
    window.hasShadow = false
    window.hidesOnDeactivate = false
    window.ignoresMouseEvents = true
    window.isReleasedWhenClosed = false
    window.isRestorable = false
    window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
    let project = FlutterDartProject()
    project.dartEntrypointArguments = ["--dock-spectrum"]
    let engine = FlutterEngine(name: "DockSpectrum", project: project, allowHeadlessExecution: false)
    let controller = FlutterViewController(engine: engine, nibName: nil, bundle: nil)
    controller.backgroundColor = .clear
    window.contentViewController = controller
    let bridge = FlutterMethodChannel(name: "lyric_flow", binaryMessenger: controller.engine.binaryMessenger)
    bridge.setMethodCallHandler { [weak self] call, result in
      if call.method == "frameStats" {
        self?.frames.record(call.arguments)
        result(nil)
        return
      }
      guard call.method == "dockReady", let self else {
        result(FlutterMethodNotImplemented)
        return
      }
      self.ready = true
      if let panel = self.panel, let controller = panel.contentViewController as? FlutterViewController {
        self.frames.attach(panel, messenger: controller.engine.binaryMessenger)
      }
      self.sendLayout()
      self.channel?.invokeMethod("style", arguments: self.style)
      result(nil)
    }
    panel = window
    channel = bridge
  }

  func reposition(to measured: NSRect? = nil) {
    guard let panel, let row = measured ?? bounds.measure()?.rect,
          let display = bounds.display else { return }
    // Resizing an idle Flutter surface can block AppKit waiting for a frame.
    // Move the strip vertically and change only the painted area inside it.
    let strip = NSRect(x: display.minX, y: row.maxY, width: display.width, height: 54)
    if panel.frame.size != strip.size {
      panel.setFrame(strip, display: true)
    } else if panel.frame.origin != strip.origin {
      panel.setFrameOrigin(strip.origin)
    }
    let fraction = (style["spectrumWidth"] as? NSNumber)?.doubleValue ?? 1
    let width = (row.width * min(1, max(0.2, fraction))).rounded()
    let rect = NSRect(x: (row.midX - display.minX - width / 2).rounded(), y: 0,
                      width: width, height: strip.height)
    guard rect != spectrumRect else { return }
    spectrumRect = rect
    if ready { sendLayout() }
  }

  private func sendLayout() {
    channel?.invokeMethod("spectrumBounds", arguments: [Double(spectrumRect.minX), Double(spectrumRect.width)])
  }

  func setLevel(_ level: NSWindow.Level) { panel?.level = level }

  func display(_ bands: [Double]) {
    guard ready, panel?.isVisible == true else { return }
    lastBands = ProcessInfo.processInfo.systemUptime
    channel?.invokeMethod("bands", arguments: bands)
  }

  func checkFrames() {
    let recent = lastBands.map { ProcessInfo.processInfo.systemUptime - $0 < 0.5 } ?? false
    frames.check(active: recent && panel?.occlusionState.contains(.visible) == true)
  }

  func hide() {
    guard panel?.isVisible == true else { return }
    if ready { channel?.invokeMethod("hidden", arguments: nil) }
    lastBands = nil
    frames.check(active: false)
    panel?.orderOut(nil)
    // Toggling a setting briefly should not repeatedly boot a Flutter engine.
    releaseTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: false) { [weak self] _ in
      guard let self, let panel = self.panel, !panel.isVisible else { return }
      self.frames.detach()
      self.channel?.setMethodCallHandler(nil)
      self.channel = nil
      self.ready = false
      self.style = [:]
      // The non-headless engine shuts down when its last view detaches.
      panel.contentViewController = nil
      panel.close()
      self.panel = nil
      self.releaseTimer = nil
    }
  }
}
