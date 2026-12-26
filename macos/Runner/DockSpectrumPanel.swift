import Cocoa
import FlutterMacOS

/// A separate click-through panel lets the lyrics move without moving the spectrum.
final class DockSpectrumPanel {
  let bounds = DockBounds()
  let frames = FrameMonitor("Dock 频谱")
  private var lastBands: TimeInterval?
  private var panel: NSPanel?
  private var nativePanel: NSPanel?
  private var native: NativeDockSpectrum? { nativePanel?.contentView as? NativeDockSpectrum }
  var needsFlutterBands: Bool { ready && panel?.isVisible == true }
  private var spectrumRect = NSRect.zero
  var isVisible: Bool { nativePanel?.isVisible == true || panel?.isVisible == true }
  private var channel: FlutterMethodChannel?
  private var ready = false
  private var releaseTimer: Timer?
  private var style: [String: Any] = [:]

  func update(_ look: [String: Any], capture: Bool, level: NSWindow.Level) {
    guard capture, look["dockSpectrum"] as? Bool == true, look["wave"] as? Int != 3 else {
      hide()
      return
    }
    let colors = look["spectrumColors"] as? [Int] ?? []
    if let mode = NativeDockSpectrum.Mode(rawValue: look["wave"] as? Int ?? -1),
       colors.count == 3 {
      hideFlutter()
      style = look
      showNative(mode, colors: colors, level: level)
      return
    }
    hideNative()
    releaseTimer?.invalidate()
    releaseTimer = nil
    let changed = (style as NSDictionary) != (look as NSDictionary)
    style = look
    if panel == nil { createFlutterPanel() }
    guard let panel else { return }
    if panel.level != level { panel.level = level }
    if changed || !panel.isVisible {
      reposition()
      if ready { channel?.invokeMethod("style", arguments: style) }
    }
    if !panel.isVisible { panel.orderFrontRegardless() }
  }

  private func showNative(_ mode: NativeDockSpectrum.Mode, colors: [Int], level: NSWindow.Level) {
    guard let row = bounds.measure()?.rect else { return }
    let frame = drawingFrame(row)
    if nativePanel == nil {
      let window = makeWindow(frame)
      let view = NativeDockSpectrum(monitor: frames)
      view.frame = NSRect(origin: .zero, size: frame.size)
      window.contentView = view
      nativePanel = window
    }
    guard let nativePanel else { return }
    native?.configure(mode, colors: colors)
    if nativePanel.frame != frame { nativePanel.setFrame(frame, display: true) }
    if nativePanel.level != level { nativePanel.level = level }
    if !nativePanel.isVisible { nativePanel.orderFrontRegardless() }
  }

  private func makeWindow(_ strip: NSRect) -> NSPanel {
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
    return window
  }

  private func createFlutterPanel() {
    guard let row = bounds.measure()?.rect, let display = bounds.display else { return }
    let window = makeWindow(flutterFrame(display, row))
    panel = window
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
      guard self.nativePanel == nil else { result(nil); return }
      self.channel?.invokeMethod("style", arguments: self.style)
      result(nil)
    }
    channel = bridge
  }

  private func drawingFrame(_ row: NSRect) -> NSRect {
    let fraction = (style["spectrumWidth"] as? NSNumber)?.doubleValue ?? 1
    let width = (row.width * min(1, max(0.2, fraction))).rounded()
    return NSRect(x: (row.midX - width / 2).rounded(), y: row.maxY,
                  width: width, height: NativeDockSpectrum.height)
  }

  private func flutterFrame(_ display: NSRect, _ row: NSRect) -> NSRect {
    NSRect(x: display.minX, y: row.maxY, width: display.width, height: 54)
  }

  func reposition(to measured: NSRect? = nil) {
    guard let row = measured ?? bounds.measure()?.rect,
          let display = bounds.display else { return }
    let drawing = drawingFrame(row)
    if let nativePanel {
      if nativePanel.frame != drawing { nativePanel.setFrame(drawing, display: true) }
      return
    }
    guard let panel else { return }
    // Resizing an idle Flutter surface can block AppKit waiting for a frame.
    // Move the strip vertically and change only the painted area inside it.
    let strip = flutterFrame(display, row)
    if panel.frame.size != strip.size {
      panel.setFrame(strip, display: true)
    } else if panel.frame.origin != strip.origin {
      panel.setFrameOrigin(strip.origin)
    }
    let rect = drawing.offsetBy(dx: -display.minX, dy: -drawing.minY)
    guard rect != spectrumRect else { return }
    spectrumRect = rect
    if ready { sendLayout() }
  }

  private func sendLayout() {
    channel?.invokeMethod("spectrumBounds", arguments: [Double(spectrumRect.minX), Double(spectrumRect.width)])
  }

  func setLevel(_ level: NSWindow.Level) { (nativePanel ?? panel)?.level = level }

  func displayNative(_ bands: [Double]) {
    guard let native, isVisible else { return }
    lastBands = ProcessInfo.processInfo.systemUptime
    native.displayBands(bands)
  }

  func display(_ bands: FlutterStandardTypedData) {
    guard ready, panel?.isVisible == true else { return }
    lastBands = ProcessInfo.processInfo.systemUptime
    channel?.invokeMethod("bands", arguments: bands)
  }

  func checkFrames() {
    let recent = lastBands.map { ProcessInfo.processInfo.systemUptime - $0 < 0.5 } ?? false
    frames.check(active: recent && (nativePanel ?? panel)?.occlusionState.contains(.visible) == true)
  }

  func hide() {
    hideNative()
    hideFlutter()
    lastBands = nil
    frames.check(active: false)
  }

  private func hideNative() {
    guard let nativePanel else { return }
    native?.clear()
    nativePanel.close()
    self.nativePanel = nil
  }

  private func hideFlutter() {
    guard panel?.isVisible == true else { return }
    if ready { channel?.invokeMethod("hidden", arguments: nil) }
    panel?.orderOut(nil)
    // Toggling a setting briefly should not repeatedly boot a Flutter engine.
    releaseTimer = Timer.scheduledTimer(withTimeInterval: 5, repeats: false) { [weak self] _ in
      guard let self, let panel = self.panel, !panel.isVisible else { return }
      self.releasePanel()
    }
  }

  private func releasePanel() {
    releaseTimer?.invalidate()
    releaseTimer = nil
    frames.detach()
    channel?.setMethodCallHandler(nil)
    channel = nil
    ready = false
    panel?.orderOut(nil)
    panel?.releaseFlutterContent()
    panel?.close()
    panel = nil
  }
}
