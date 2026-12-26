import Cocoa
import FlutterMacOS

/// Receives counters only. No frame history, lyrics, or audio are retained.
final class FrameMonitor {
  private var panelChannel: FlutterMethodChannel?
  private var observer: NSObjectProtocol?
  private weak var panel: NSWindow?
  private var visible: Bool?
  private let name: String
  private var frames = 0, slow = 0, worstUs = 0, stalls = 0
  private var lastReport: TimeInterval?
  private var stalled = false
  private let clock: () -> TimeInterval

  init(_ name: String, clock: @escaping () -> TimeInterval = { ProcessInfo.processInfo.systemUptime }) {
    self.name = name
    self.clock = clock
  }

  // Attach after the Dart engine is ready so the initial state cannot be lost.
  func attach(_ window: NSWindow, messenger: FlutterBinaryMessenger) {
    detach()
    panel = window
    panelChannel = FlutterMethodChannel(name: "lyric_flow/panel", binaryMessenger: messenger)
    observer = NotificationCenter.default.addObserver(
      forName: NSWindow.didChangeOcclusionStateNotification, object: window, queue: .main
    ) { [weak self] _ in self?.syncVisibility() }
    syncVisibility()
  }

  func detach() {
    if let observer { NotificationCenter.default.removeObserver(observer) }
    observer = nil
    panelChannel = nil
    panel = nil
    visible = nil
    check(active: false)
  }

  private func syncVisibility() {
    guard let panel else { return }
    let next = panel.isVisible && panel.occlusionState.contains(.visible)
    guard visible != next else { return }
    visible = next
    panelChannel?.invokeMethod("visible", arguments: next)
  }

  deinit {
    if let observer { NotificationCenter.default.removeObserver(observer) }
  }

  func recordDraw(seconds: TimeInterval) {
    let elapsed = Int(seconds * 1_000_000)
    frames += 1
    if elapsed > 16667 { slow += 1 }
    worstUs = max(worstUs, elapsed)
    if lastReport != nil { lastReport = clock() }
    stalled = false
  }

  func record(_ arguments: Any?) {
    guard let data = arguments as? [String: Int],
          let count = data["frames"], let missed = data["slow"],
          let peak = data["worstUs"] else { return }
    frames += count
    slow += missed
    worstUs = max(worstUs, peak)
    if lastReport != nil { lastReport = clock() }
    stalled = false
  }

  // Timings arrive in batches. Allow for both engine and Dart batching.
  func check(active: Bool) {
    syncVisibility()
    guard active else {
      lastReport = nil
      stalled = false
      return
    }
    guard let lastReport else { self.lastReport = clock(); return }
    if !stalled && clock() - lastReport >= 4 {
      stalled = true
      stalls += 1
      if visible == true { panelChannel?.invokeMethod("recover", arguments: nil) }
      NSLog("LyricFlow %@ 连续 4 秒未收到帧统计", name)
    }
  }

  var summary: String { localizedSummary([:]) }

  func localizedSummary(_ labels: [String: String]) -> String {
    func text(_ key: String) -> String { labels[key] ?? key }
    let status = stalled ? " · " + text("等待画面恢复") : ""
    let peak = Int((Double(worstUs) / 1000).rounded())
    return "\(text(name))   \(text("慢帧")) \(slow)/\(frames) · \(text("峰值")) \(peak) ms · \(text("停顿")) \(stalls)\(status)"
  }

  func reset() {
    frames = 0
    slow = 0
    worstUs = 0
    stalls = 0
    check(active: false)
  }
}
