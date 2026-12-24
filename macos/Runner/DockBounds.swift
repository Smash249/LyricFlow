import Cocoa

/// The Dock's reported window can cover the entire display. Its hit region
/// at the middle of the bottom inset follows the actual row of tiles.
final class DockBounds {
  private var previous: NSRect?
  private(set) var display: NSRect?
  private var dockID = 0
  private var checkedAt = -Double.infinity

  func measure(force: Bool = false) -> (rect: NSRect, ratio: CGFloat)? {
    let screens = NSScreen.screens
    guard let screen = screens.first(where: { $0.visibleFrame.minY - $0.frame.minY > 2 })
      ?? screens.first else { return nil }
    let frame = screen.frame
    let top = screen.visibleFrame.minY
    let now = ProcessInfo.processInfo.systemUptime
    if frame != display {
      previous = nil
      display = frame
    }
    if !force, let previous, previous.maxY == top, now - checkedAt < 0.08 {
      return (previous, previous.width / frame.width)
    }
    checkedAt = now
    let y = frame.minY + max(1, (top - frame.minY) / 2)
    func window(_ x: CGFloat) -> Int {
      NSWindow.windowNumber(at: NSPoint(x: x, y: y), belowWindowWithWindowNumber: 0)
    }
    let id = window(frame.midX)
    if id > 0 && (id == dockID || isDock(id)) {
      dockID = id
      if let old = previous, old.maxY == top,
         window(old.minX) == id, window(old.minX - 1) != id,
         window(old.maxX - 1) == id, window(old.maxX) != id {
        return (old, old.width / frame.width)
      }
      let span = Self.span(in: frame, contains: { window($0) == id })
      if span.width > 0 && span.width < frame.width {
        previous = NSRect(x: span.minX, y: frame.minY, width: span.width, height: top - frame.minY)
      }
    }
    // Keep the last measurement while the Dock is hidden or covered.
    let width = previous?.width ?? frame.width * 0.55
    let x = previous?.minX ?? (frame.midX - width / 2).rounded()
    return (NSRect(x: x, y: frame.minY, width: width, height: top - frame.minY), width / frame.width)
  }

  private func isDock(_ id: Int) -> Bool {
    guard let info = CGWindowListCopyWindowInfo(.optionIncludingWindow, CGWindowID(id))
      as? [[String: Any]], let pid = info.first?[kCGWindowOwnerPID as String] as? pid_t
      else { return false }
    return NSRunningApplication(processIdentifier: pid)?.bundleIdentifier == "com.apple.dock"
  }

  static func span(in frame: NSRect, contains: (CGFloat) -> Bool) -> NSRect {
    func edge(_ outside: Int, _ inside: Int) -> Int {
      var a = outside, b = inside
      while abs(a - b) > 1 {
        let mid = a + (b - a) / 2
        if contains(CGFloat(mid)) { b = mid } else { a = mid }
      }
      return b
    }
    let left = edge(Int(frame.minX) - 1, Int(frame.midX))
    let right = edge(Int(frame.maxX), Int(frame.midX))
    return NSRect(x: left, y: 0, width: right - left + 1, height: 0)
  }
}
